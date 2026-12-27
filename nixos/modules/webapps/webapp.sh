# webapp: Omarchy-style web apps on Chromium (ungoogled-chromium).
#
#   webapp add <name> <url> [icon]   new web app: a launcher entry with its own
#                                    icon (the site's own by default; or an image
#                                    URL or file) and window class
#   webapp list                      the ones you've made
#   webapp remove <name>             take one away again
#   webapp open <url>                what the launcher entries run
#
# They open in Chromium's app mode (no tabs or address bar), in their own
# Chromium profile, so Firefox stays your browser and web-app logins stay
# separate from it.

apps="$HOME/.local/share/applications"
icons="$HOME/.local/share/icons/hicolor/256x256/apps"
profile="$HOME/.local/share/webapps/chromium"

usage() {
    cat <<'USAGE'
webapp add <name> <url> [icon]   new web app (icon: the site's own, or an image URL or file)
webapp list                      the ones you've made
webapp remove <name>             take one away again
webapp open <url>                open a site as an app (what the launcher entries run)
USAGE
}

slug() {
    printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-//; s/-$//'
}

# Chromium's Wayland app id for an --app window: chrome-<host>_<path, / as _>-Default
appid() {
    local rest="${1#*://}" host path
    host="${rest%%/*}"
    path="/${rest#"$host"}"
    path="${path#/}"
    [ -n "$path" ] || path="/"
    printf 'chrome-%s_%s-Default' "$host" "${path//\//_}"
}

case "${1:-}" in
    open)
        [ -n "${2:-}" ] || { usage; exit 1; }
        mkdir -p "$profile"
        exec chromium --app="$2" --user-data-dir="$profile" \
            --ozone-platform-hint=auto --enable-features=TouchpadOverscrollHistoryNavigation \
            --no-first-run --no-default-browser-check
        ;;

    add)
        name="${2:-}" url="${3:-}" icon="${4:-}"
        [ -n "$name" ] && [ -n "$url" ] || { usage; exit 1; }
        case "$url" in http://* | https://*) ;; *) url="https://$url" ;; esac
        id="webapp-$(slug "$name")"
        host="${url#*://}"; host="${host%%/*}"
        mkdir -p "$apps" "$icons"

        # Icon: given file, given image URL, or the site's own (via its favicon service)
        if [ -n "$icon" ] && [ -f "$icon" ]; then
            magick "$icon" -resize 256x256 "$icons/$id.png"
        else
            src="${icon:-https://www.google.com/s2/favicons?domain=$host&sz=256}"
            if curl -fsSL "$src" -o "$icons/$id.tmp"; then
                magick "$icons/$id.tmp[0]" -resize 256x256 "$icons/$id.png" || true
                rm -f "$icons/$id.tmp"
            fi
        fi
        [ -f "$icons/$id.png" ] && iconName="$id" || iconName="applications-internet"

        cat > "$apps/$id.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=$name
Comment=Web app: $url
Exec=webapp open $url
Icon=$iconName
StartupWMClass=$(appid "$url")
Categories=Network;WebBrowser;
X-WebApp=true
DESKTOP
        update-desktop-database "$apps" 2>/dev/null || true
        echo "Added $name ($url)"
        echo "  launcher entry: $apps/$id.desktop"
        echo "  window class:   $(appid "$url")"
        ;;

    list)
        shopt -s nullglob
        found=0
        for f in "$apps"/webapp-*.desktop; do
            found=1
            printf '%-24s %s\n' "$(sed -n 's/^Name=//p' "$f")" "$(sed -n 's/^Comment=Web app: //p' "$f")"
        done
        [ "$found" = 1 ] || echo "No web apps yet: webapp add <name> <url>"
        ;;

    remove)
        [ -n "${2:-}" ] || { usage; exit 1; }
        id="webapp-$(slug "$2")"
        if [ -f "$apps/$id.desktop" ]; then
            rm -f "$apps/$id.desktop" "$icons/$id.png"
            update-desktop-database "$apps" 2>/dev/null || true
            echo "Removed $2"
        else
            echo "No web app called $2 (see: webapp list)"
            exit 1
        fi
        ;;

    *)
        usage
        [ -n "${1:-}" ] && exit 1 || exit 0
        ;;
esac
