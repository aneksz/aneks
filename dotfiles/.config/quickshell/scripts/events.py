#!/usr/bin/env python3
"""calendar.py: the bar's local calendar.

Events are plain .ics files, one per event, in ~/.local/share/calendars/personal
(a "vdir", the layout khal and vdirsyncer use, so either can be pointed at the
same folder later). Nothing leaves the PC.

  events.py list <from YYYY-MM-DD> <to YYYY-MM-DD>
      JSON list of event occurrences in that range (inclusive), sorted:
      {"uid", "title", "date", "start", "end", "allDay", "repeat"}
  events.py add <YYYY-MM-DD> <title> [--start HH:MM] [--end HH:MM]
                  [--repeat none|daily|weekly|monthly|yearly]
  events.py delete <uid>
  events.py remind
      Sends due reminders as notifications (the bar runs this every 30 s):
      timed events 10 minutes before and when they start, all-day events at
      9:00 that day. Each is sent once (kept in ~/.local/state/aneks).

Repeating events: DAILY/WEEKLY/MONTHLY/YEARLY with INTERVAL, COUNT and UNTIL
are understood (enough for anything made here, and most simple imports).

Victorian public holidays are worked out by rule and listed too (uid
"holiday:<date>", "holiday": true; they can't be deleted). Set
AN_CAL_HOLIDAYS=none to turn them off.
"""
import calendar as cal
import datetime as dt
import json
import os
import sys
import uuid

DIR = os.path.join(os.environ.get("XDG_DATA_HOME", os.path.expanduser("~/.local/share")),
                   "calendars", "personal")


# ── reading .ics ───────────────────────────────────────────────────────
def unfold(text):
    lines = []
    for raw in text.replace("\r\n", "\n").split("\n"):
        if raw[:1] in (" ", "\t") and lines:
            lines[-1] += raw[1:]
        else:
            lines.append(raw)
    return lines


def unescape(v):
    return (v.replace("\\n", "\n").replace("\\N", "\n").replace("\\,", ",")
             .replace("\\;", ";").replace("\\\\", "\\"))


def parse_when(params, value):
    """-> (datetime or date, all_day). UTC times become local; TZID and
    floating times are taken as local (good enough on one PC)."""
    value = value.strip()
    if "VALUE=DATE" in params or len(value) == 8:
        return dt.datetime.strptime(value[:8], "%Y%m%d").date(), True
    t = dt.datetime.strptime(value[:15], "%Y%m%dT%H%M%S")
    if value.endswith("Z"):
        t = t.replace(tzinfo=dt.timezone.utc).astimezone().replace(tzinfo=None)
    return t, False


def read_events():
    events = []
    if not os.path.isdir(DIR):
        return events
    for name in os.listdir(DIR):
        if not name.endswith(".ics"):
            continue
        try:
            with open(os.path.join(DIR, name), encoding="utf-8", errors="replace") as f:
                lines = unfold(f.read())
        except OSError:
            continue
        ev, depth = None, 0
        for line in lines:
            if line == "BEGIN:VEVENT":
                ev, depth = {"file": name}, 0
                continue
            if ev is None:
                continue
            if line.startswith("BEGIN:"):
                depth += 1            # VALARM and the like
                continue
            if line.startswith("END:") and depth:
                depth -= 1
                continue
            if line == "END:VEVENT":
                if "start" in ev:
                    events.append(ev)
                ev = None
                continue
            if depth or ":" not in line:
                continue
            key, value = line.split(":", 1)
            prop, _, params = key.partition(";")
            if prop == "UID":
                ev["uid"] = value.strip()
            elif prop == "SUMMARY":
                ev["title"] = unescape(value)
            elif prop == "DTSTART":
                ev["start"], ev["allDay"] = parse_when(params, value)
            elif prop == "DTEND":
                ev["end"], _ = parse_when(params, value)
            elif prop == "RRULE":
                ev["rrule"] = dict(p.split("=", 1) for p in value.split(";") if "=" in p)
    return events


# ── occurrences ────────────────────────────────────────────────────────
def add_months(d, n):
    y, m = divmod(d.month - 1 + n, 12)
    y += d.year
    m += 1
    if d.day > cal.monthrange(y, m)[1]:
        return None           # e.g. the 31st in a short month: skipped, as calendars do
    return d.replace(year=y, month=m)


def occurrences(ev, first, last):
    start = ev["start"]
    day0 = start if ev["allDay"] else start.date()
    rule = ev.get("rrule")
    if not rule:
        if first <= day0 <= last:
            yield day0
        return
    freq = rule.get("FREQ", "")
    step = max(1, int(rule.get("INTERVAL", "1") or 1))
    count = int(rule["COUNT"]) if rule.get("COUNT", "").isdigit() else None
    until = None
    if rule.get("UNTIL"):
        u, _ = parse_when("", rule["UNTIL"])
        until = u if isinstance(u, dt.date) and not isinstance(u, dt.datetime) else u.date()
    n = 0
    i = 0
    while True:
        if freq == "DAILY":
            d = day0 + dt.timedelta(days=i * step)
        elif freq == "WEEKLY":
            d = day0 + dt.timedelta(weeks=i * step)
        elif freq == "MONTHLY":
            d = add_months(day0, i * step)
        elif freq == "YEARLY":
            d = add_months(day0, i * step * 12)
        else:
            d = day0 if i == 0 else None
            if i > 0:
                return
        i += 1
        if i > 20000:
            return
        if d is None:
            continue
        if d > last or (until and d > until):
            return
        n += 1
        if count is not None and n > count:
            return
        if d >= first:
            yield d


# ── Victorian public holidays ──────────────────────────────────────────
# The day before the AFL Grand Final is set each year by the government once
# the AFL fixes the date. Known ones go here; otherwise it's the usual
# Friday before the last Saturday in September, marked as not yet confirmed.
GRAND_FINAL_FRIDAY = {2024: (9, 27), 2025: (9, 26), 2026: (9, 25)}


def easter(y):
    """Gregorian Easter Sunday (anonymous algorithm)."""
    a, b, c = y % 19, y // 100, y % 100
    d, e = b // 4, b % 4
    f = (b + 8) // 25
    g = (b - f + 1) // 3
    h = (19 * a + b - d - g + 15) % 30
    i, k = c // 4, c % 4
    l = (32 + 2 * e + 2 * i - h - k) % 7
    m = (a + 11 * h + 22 * l) // 451
    month = (h + l - 7 * m + 114) // 31
    day = (h + l - 7 * m + 114) % 31 + 1
    return dt.date(y, month, day)


def nth_weekday(y, month, weekday, n):
    d = dt.date(y, month, 1)
    d += dt.timedelta(days=(weekday - d.weekday()) % 7)
    return d + dt.timedelta(weeks=n - 1)


def vic_holidays(y):
    h = []
    def add(d, name):
        h.append((d, name))
    ny = dt.date(y, 1, 1)
    add(ny, "New Year's Day")
    if ny.weekday() >= 5:
        add(ny + dt.timedelta(days=7 - ny.weekday()), "New Year's Day (additional)")
    au = dt.date(y, 1, 26)
    add(au, "Australia Day")
    if au.weekday() >= 5:
        add(au + dt.timedelta(days=7 - au.weekday()), "Australia Day (additional)")
    add(nth_weekday(y, 3, 0, 2), "Labour Day")
    es = easter(y)
    add(es - dt.timedelta(days=2), "Good Friday")
    add(es - dt.timedelta(days=1), "Easter Saturday")
    add(es, "Easter Sunday")
    add(es + dt.timedelta(days=1), "Easter Monday")
    add(dt.date(y, 4, 25), "Anzac Day")                 # Victoria adds no extra day
    add(nth_weekday(y, 6, 0, 2), "King's Birthday")
    if y in GRAND_FINAL_FRIDAY:
        add(dt.date(y, *GRAND_FINAL_FRIDAY[y]), "AFL Grand Final Friday")
    elif y >= 2015:
        last_sat = dt.date(y, 9, 30) - dt.timedelta(days=(dt.date(y, 9, 30).weekday() - 5) % 7)
        add(last_sat - dt.timedelta(days=1), "AFL Grand Final Friday (to be confirmed)")
    add(nth_weekday(y, 11, 1, 1), "Melbourne Cup")
    xmas, boxing = dt.date(y, 12, 25), dt.date(y, 12, 26)
    add(xmas, "Christmas Day")
    add(boxing, "Boxing Day")
    wd = xmas.weekday()
    if wd == 5:        # Sat/Sun: extra Monday and Tuesday
        add(dt.date(y, 12, 27), "Christmas Day (additional)")
        add(dt.date(y, 12, 28), "Boxing Day (additional)")
    elif wd == 6:      # Sun/Mon: extra Tuesday
        add(dt.date(y, 12, 27), "Christmas Day (additional)")
    elif wd == 4:      # Fri/Sat: extra Monday
        add(dt.date(y, 12, 28), "Boxing Day (additional)")
    return h


def holidays_between(first, last):
    if os.environ.get("AN_CAL_HOLIDAYS", "vic").lower() == "none":
        return []
    out = []
    for y in range(first.year, last.year + 1):
        for d, name in vic_holidays(y):
            if first <= d <= last:
                out.append({"uid": f"holiday:{d.isoformat()}:{name}", "title": name, "date": d.isoformat(),
                            "allDay": True, "repeat": "none", "start": "", "end": "", "holiday": True})
    return out


def cmd_list(a, b):
    first = dt.date.fromisoformat(a)
    last = dt.date.fromisoformat(b)
    out = holidays_between(first, last)
    for ev in read_events():
        repeat = ev.get("rrule", {}).get("FREQ", "none").lower()
        for d in occurrences(ev, first, last):
            item = {"uid": ev.get("uid", ev["file"]), "title": ev.get("title", "(no title)"),
                    "date": d.isoformat(), "allDay": ev["allDay"], "repeat": repeat,
                    "start": "", "end": "", "holiday": False}
            if not ev["allDay"]:
                item["start"] = ev["start"].strftime("%H:%M")
                end = ev.get("end")
                if isinstance(end, dt.datetime):
                    item["end"] = end.strftime("%H:%M")
            out.append(item)
    out.sort(key=lambda e: (e["date"], not e["holiday"], not e["allDay"], e["start"], e["title"].lower()))
    print(json.dumps(out))


# ── writing ────────────────────────────────────────────────────────────
def escape(v):
    return (v.replace("\\", "\\\\").replace(";", "\\;").replace(",", "\\,")
             .replace("\n", "\\n"))


def fold(line):
    out, b = [], line.encode()
    while len(b) > 75:
        cut = 75
        while cut > 0 and (b[cut] & 0xC0) == 0x80:   # don't split a UTF-8 character
            cut -= 1
        out.append(b[:cut].decode())
        b = b" " + b[cut:]
    out.append(b.decode())
    return "\r\n".join(out)


def cmd_add(args):
    date = dt.date.fromisoformat(args[0])
    title = args[1].strip() or "(no title)"
    opts = {}
    rest = args[2:]
    while rest:
        k = rest.pop(0)
        if k in ("--start", "--end", "--repeat") and rest:
            opts[k[2:]] = rest.pop(0)
    start, end = opts.get("start", ""), opts.get("end", "")
    repeat = opts.get("repeat", "none").lower()

    uid = f"{uuid.uuid4()}@aneks"
    stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//aneks//bar calendar//EN",
             "BEGIN:VEVENT", f"UID:{uid}", f"DTSTAMP:{stamp}", f"SUMMARY:{escape(title)}"]
    if start:
        s = dt.datetime.combine(date, dt.time.fromisoformat(start))
        e = dt.datetime.combine(date, dt.time.fromisoformat(end)) if end else s + dt.timedelta(hours=1)
        if e <= s:
            e += dt.timedelta(days=1)      # ends after midnight
        lines += [f"DTSTART:{s:%Y%m%dT%H%M%S}", f"DTEND:{e:%Y%m%dT%H%M%S}"]
    else:
        lines += [f"DTSTART;VALUE=DATE:{date:%Y%m%d}",
                  f"DTEND;VALUE=DATE:{date + dt.timedelta(days=1):%Y%m%d}"]
    if repeat in ("daily", "weekly", "monthly", "yearly"):
        lines.append(f"RRULE:FREQ={repeat.upper()}")
    lines += ["END:VEVENT", "END:VCALENDAR"]

    os.makedirs(DIR, exist_ok=True)
    path = os.path.join(DIR, uid.split("@")[0] + ".ics")
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8", newline="") as f:
        f.write("\r\n".join(fold(l) for l in lines) + "\r\n")
    os.replace(tmp, path)
    print(uid)


def cmd_delete(uid):
    for ev in read_events():
        if ev.get("uid", ev["file"]) == uid:
            os.remove(os.path.join(DIR, ev["file"]))
            return
    sys.exit(f"no event {uid}")


# ── reminders ──────────────────────────────────────────────────────────
STATE = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")),
                     "aneks", "event-reminders")
SOON = dt.timedelta(minutes=10)
LATE = dt.timedelta(minutes=5)       # a start missed by more than this (PC asleep) is skipped
ALLDAY_AT = dt.time(9, 0)


def cmd_remind():
    import subprocess
    now = dt.datetime.now().replace(microsecond=0)
    today = now.date()
    try:
        with open(STATE) as f:
            sent = set(l.strip() for l in f if l.strip())
    except OSError:
        sent = set()
    # forget anything older than yesterday
    keep = {k for k in sent if k.count("|") == 2 and k.split("|")[1] >= (today - dt.timedelta(days=1)).isoformat()}
    due = []
    for ev in read_events():
        for d in occurrences(ev, today, today):
            uid, title = ev.get("uid", ev["file"]), ev.get("title", "(no title)")
            if ev["allDay"]:
                if now.time() >= ALLDAY_AT:
                    due.append((f"{uid}|{d}|day", title, "Today"))
                continue
            start = dt.datetime.combine(d, ev["start"].time())
            end = ev.get("end")
            span = start.strftime("%H:%M") + (f"–{end:%H:%M}" if isinstance(end, dt.datetime) else "")
            if start - SOON <= now < start:
                mins = max(1, round((start - now).total_seconds() / 60))
                due.append((f"{uid}|{d}|soon", title, f"In {mins} min · {span}"))
            elif start <= now < start + LATE:
                due.append((f"{uid}|{d}|now", title, f"Now · {span}"))
    for key, title, body in due:
        if key in keep:
            continue
        keep.add(key)
        subprocess.run(["notify-send", "-a", "Calendar", "-i", "x-office-calendar", title, body],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    tmp = STATE + ".tmp"
    with open(tmp, "w") as f:
        f.write("\n".join(sorted(keep)) + ("\n" if keep else ""))
    os.replace(tmp, STATE)


def main():
    a = sys.argv[1:]
    if len(a) >= 3 and a[0] == "list":
        cmd_list(a[1], a[2])
    elif len(a) >= 3 and a[0] == "add":
        cmd_add(a[1:])
    elif len(a) == 2 and a[0] == "delete":
        cmd_delete(a[1])
    elif a == ["remind"]:
        cmd_remind()
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
