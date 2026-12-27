#!/usr/bin/env python3
"""Spotify Web API helper for the Quickshell bars: like button and queue.

The Spotify app on Linux doesn't share its queue or let other programs like
songs over MPRIS, so this talks to the Web API with your own developer app
(Development Mode, which needs Premium). Standard library only.

  spotify-api.py login [client-id]   sign in once (opens the browser)
  spotify-api.py now                 current track, liked?, queue  (one JSON line)
  spotify-api.py like <uri>          add to Liked Songs
  spotify-api.py unlike <uri>        remove from Liked Songs
  spotify-api.py logout              forget the sign-in

Sign-in uses Authorization Code with PKCE (no client secret anywhere).
The client id is kept in ~/.config/aneks/spotify.json and the tokens in
~/.local/state/aneks/spotify-token.json (readable only by you); neither is
in the dotfiles repo.

In the developer dashboard, the app's redirect URI must be exactly
  http://127.0.0.1:8898/callback
"""
import base64
import hashlib
import http.server
import json
import os
import re
import secrets
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

HOME = os.path.expanduser("~")
CONFIG = os.path.join(HOME, ".config/aneks/spotify.json")
STATE_DIR = os.path.join(HOME, ".local/state/aneks")
TOKEN = os.path.join(STATE_DIR, "spotify-token.json")
PORT = 8898
REDIRECT = f"http://127.0.0.1:{PORT}/callback"
SCOPES = "user-library-read user-library-modify user-read-playback-state user-read-currently-playing"
API = "https://api.spotify.com/v1"


def out(obj):
    print(json.dumps(obj), flush=True)


def read_json(path):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def write_private(path, obj):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        json.dump(obj, f)
    os.replace(tmp, path)


def client_id():
    c = read_json(CONFIG) or {}
    return c.get("client_id", "")


def post_token(params):
    data = urllib.parse.urlencode(params).encode()
    req = urllib.request.Request("https://accounts.spotify.com/api/token", data=data,
                                 headers={"Content-Type": "application/x-www-form-urlencoded"})
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.load(r)


def save_tokens(t, old=None):
    write_private(TOKEN, {
        "access_token": t["access_token"],
        # Spotify may or may not send a new refresh token; keep the old one if not
        "refresh_token": t.get("refresh_token") or (old or {}).get("refresh_token", ""),
        "expires_at": time.time() + int(t.get("expires_in", 3600)) - 60,
    })


def access_token():
    t = read_json(TOKEN)
    if not t or not t.get("refresh_token"):
        return None
    if time.time() < t.get("expires_at", 0):
        return t["access_token"]
    new = post_token({"grant_type": "refresh_token", "refresh_token": t["refresh_token"],
                      "client_id": client_id()})
    save_tokens(new, t)
    return new["access_token"]


def api(method, path, query=None):
    tok = access_token()
    if not tok:
        raise PermissionError("login")
    url = API + path + ("?" + urllib.parse.urlencode(query, safe=":,") if query else "")
    req = urllib.request.Request(url, method=method, headers={"Authorization": "Bearer " + tok})
    if method in ("PUT", "POST", "DELETE"):
        req.data = b""
    with urllib.request.urlopen(req, timeout=10) as r:
        body = r.read()
        return json.loads(body) if body.strip() else None


def artists(item):
    if item.get("type") == "episode":
        return (item.get("show") or {}).get("name", "")
    return ", ".join(a.get("name", "") for a in item.get("artists", []))


def art(item):
    imgs = (item.get("album") or {}).get("images") or item.get("images") or []
    # the smallest that's still at least 64 px
    imgs = sorted(imgs, key=lambda i: i.get("width") or 0)
    for i in imgs:
        if (i.get("width") or 0) >= 64:
            return i.get("url", "")
    return imgs[-1].get("url", "") if imgs else ""


def brief(item):
    return {"uri": item.get("uri", ""), "name": item.get("name", ""),
            "artist": artists(item), "art": art(item)}


# ── commands ─────────────────────────────────────────────────────────────

def cmd_now():
    q = api("GET", "/me/player/queue") or {}
    cur = q.get("currently_playing")
    res = {"ok": True, "current": brief(cur) if cur else None, "liked": False,
           "queue": [brief(i) for i in (q.get("queue") or [])[:20] if i]}
    if cur and cur.get("uri"):
        liked = api("GET", "/me/library/contains", {"uris": cur["uri"]})
        res["liked"] = bool(liked and liked[0])
    out(res)


def cmd_like(uri, on):
    api("PUT" if on else "DELETE", "/me/library", {"uris": uri})
    out({"ok": True, "uri": uri, "liked": on})


def cmd_logout():
    try:
        os.remove(TOKEN)
    except OSError:
        pass
    out({"ok": True})


def cmd_login(cid):
    # The bar passes whatever is on the clipboard: use it if it looks like a
    # Client ID (32 hex characters), otherwise the one saved last time
    cid = cid.strip()
    if not re.fullmatch(r"[0-9a-fA-F]{32}", cid):
        cid = client_id()
    if not cid:
        out({"ok": False, "error": "Copy your app's Client ID first, then press Connect"})
        return
    c = read_json(CONFIG) or {}
    c["client_id"] = cid
    os.makedirs(os.path.dirname(CONFIG), exist_ok=True)
    with open(CONFIG, "w") as f:
        json.dump(c, f)

    verifier = secrets.token_urlsafe(64)
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).rstrip(b"=").decode()
    state = secrets.token_urlsafe(16)
    url = "https://accounts.spotify.com/authorize?" + urllib.parse.urlencode({
        "client_id": cid, "response_type": "code", "redirect_uri": REDIRECT, "scope": SCOPES,
        "code_challenge_method": "S256", "code_challenge": challenge, "state": state})

    got = {}

    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            u = urllib.parse.urlparse(self.path)
            if u.path != "/callback":
                self.send_response(404)
                self.end_headers()
                return
            q = urllib.parse.parse_qs(u.query)
            got["code"] = (q.get("code") or [""])[0]
            got["state"] = (q.get("state") or [""])[0]
            got["error"] = (q.get("error") or [""])[0]
            ok = got["code"] and got["state"] == state
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            msg = "Spotify is connected to the bar. You can close this tab." if ok \
                else "Sign-in didn't finish (" + (got["error"] or "state mismatch") + "). Try again from the bar."
            self.wfile.write(("<html><body style='font:16px sans-serif;padding:3em'>" + msg + "</body></html>").encode())

        def log_message(self, *a):
            pass

    try:
        srv = http.server.HTTPServer(("127.0.0.1", PORT), Handler)
    except OSError:
        out({"ok": False, "error": f"Port {PORT} is busy; close whatever uses it and try again"})
        return
    srv.timeout = 1
    subprocess.Popen(["xdg-open", url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    end = time.time() + 180
    while "code" not in got and time.time() < end:
        srv.handle_request()
    srv.server_close()

    if not got.get("code") or got.get("state") != state:
        out({"ok": False, "error": got.get("error") or "Sign-in timed out"})
        return
    t = post_token({"grant_type": "authorization_code", "code": got["code"], "redirect_uri": REDIRECT,
                    "client_id": cid, "code_verifier": verifier})
    save_tokens(t)
    out({"ok": True})


def main():
    a = sys.argv[1:]
    try:
        if not a:
            print(__doc__)
        elif a[0] == "now":
            cmd_now()
        elif a[0] == "like" and len(a) > 1:
            cmd_like(a[1], True)
        elif a[0] == "unlike" and len(a) > 1:
            cmd_like(a[1], False)
        elif a[0] == "login":
            cmd_login(a[1] if len(a) > 1 else client_id())
        elif a[0] == "logout":
            cmd_logout()
        else:
            print(__doc__)
    except PermissionError:
        out({"ok": False, "error": "login"})
    except urllib.error.HTTPError as e:
        # 401: the sign-in was revoked or the app changed; ask again
        # (a 400 from the token endpoint means the saved sign-in is no good)
        token_fail = e.code == 400 and "accounts.spotify.com" in (e.geturl() or "")
        out({"ok": False, "error": "login" if (e.code == 401 or token_fail) and a[0] != "login" else f"Spotify said {e.code}"})
    except (urllib.error.URLError, TimeoutError, OSError) as e:
        out({"ok": False, "error": "offline"})


if __name__ == "__main__":
    main()
