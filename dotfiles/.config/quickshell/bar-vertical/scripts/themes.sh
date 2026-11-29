#!/usr/bin/env bash
# One JSON line per theme for the theme switcher:
# {"name":"tokyo-night","bg":"#1a1b26","fg":"#c0caf5","accent":"#7aa2f7",
#  "dots":["#f7768e","#9ece6a","#e0af68","#bb9af7"],"thumb":"/home/igor/.cache/theme-thumbs/tokyo-night.jpg"}
# Wallpaper thumbnails are shared with bar2's switcher (same cache folder) and
# only remade when missing or older than the wallpaper.
themes="$HOME/.config/themes"
walls="$HOME/Pictures/Wallpapers/themes"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/theme-thumbs"
mkdir -p "$cache"

get() { sed -n "s/^$1[[:space:]]*=[[:space:]]*[\"']\([^\"']*\)[\"'].*/\1/p" "$2" | head -n1; }

for dir in "$themes"/*/; do
    name=$(basename "$dir")
    toml="$dir/colors.toml"
    [ -f "$toml" ] || continue

    thumb=""
    wall=$(get wallpaper_dp1 "$toml")
    if [ -n "$wall" ]; then
        src="$walls/$name/$wall"
        [ -f "$src" ] || src="$dir/wallpapers/$wall"
        out="$cache/$name.jpg"
        if [ -f "$src" ] && command -v magick >/dev/null && { [ ! -f "$out" ] || [ "$src" -nt "$out" ]; }; then
            magick "${src}[0]" -resize 640x360^ -gravity center -extent 640x360 -quality 85 "$out" 2>/dev/null
        fi
        [ -f "$out" ] && thumb=$out
    fi

    printf '{"name":"%s","bg":"%s","fg":"%s","accent":"%s","dots":["%s","%s","%s","%s"],"thumb":"%s"}\n' \
        "$name" "$(get background "$toml")" "$(get fg0 "$toml")" "$(get accent "$toml")" \
        "$(get color1 "$toml")" "$(get color2 "$toml")" "$(get color3 "$toml")" "$(get color5 "$toml")" "$thumb"
done
