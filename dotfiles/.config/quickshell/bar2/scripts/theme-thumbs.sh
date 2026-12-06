#!/usr/bin/env bash
# Makes a small wallpaper thumbnail for each theme (for the theme switcher's cards):
# the wallpaper last used with the theme, else its default from colors.toml
# and prints one "name<TAB>thumbnail path" line per theme that has one.
# Thumbnails are only (re)made when missing or older than the wallpaper, so reruns are cheap.

themes="$HOME/.config/themes"
walls="$HOME/Pictures/Wallpapers/themes"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/theme-thumbs"
remember="${XDG_STATE_HOME:-$HOME/.local/state}/aneks/theme-wallpapers"   # last wallpaper per theme
mkdir -p "$cache"
get() { sed -n "s/^$1[[:space:]]*=[[:space:]]*[\"']\([^\"']*\)[\"'].*/\1/p" "$2" | head -n1; }

have_magick=0
command -v magick >/dev/null 2>&1 && have_magick=1

for dir in "$themes"/*/; do
    name=$(basename "$dir")
    toml="$dir/colors.toml"
    [ -f "$toml" ] || continue

    # Thumbnail source: the wallpaper last used with this theme, else its default
    src=""
    [ -f "$remember/$name" ] && src=$(head -n1 "$remember/$name")
    if [ ! -f "$src" ]; then
        src=""
        wall=$(get wallpaper_dp1 "$toml")
        if [ -n "$wall" ]; then
            src="$walls/$name/$wall"
            [ -f "$src" ] || src="$dir/wallpapers/$wall"     # older per-theme layout
        fi
    fi
    [ -n "$src" ] || continue
    out="$cache/$name.jpg"

    if [ -f "$src" ] && [ "$have_magick" = 1 ] && { [ ! -f "$out" ] || [ "$src" -nt "$out" ] || [ "$(cat "$out.src" 2>/dev/null)" != "$src" ]; }; then
        # first frame only, cropped to 16:9 around the centre
        magick "${src}[0]" -resize 640x360^ -gravity center -extent 640x360 -quality 85 "$out" 2>/dev/null \
            && printf '%s\n' "$src" > "$out.src"
    fi

    [ -f "$out" ] && printf '%s\t%s\n' "$name" "$out"
done
exit 0
