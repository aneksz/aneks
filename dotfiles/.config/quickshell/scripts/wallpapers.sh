#!/usr/bin/env bash
# wallpapers.sh <landscape|portrait>
# Lists theme wallpapers for the pickers in both bars, from
# ~/Pictures/Wallpapers/themes/<theme>/ (the same folders apply-theme.sh uses).
# Prints the theme folders that have at least one matching image, then "@@",
# then the matching images. Taller-than-wide images are "portrait" (DP-3),
# everything else "landscape" (DP-1). A theme with no portrait images shows
# its landscape ones under portrait instead, so every theme is listed there.
# Each image's shape is measured once with ImageMagick and cached by
# modification time, so later runs only measure new or changed files.
# Without ImageMagick every image is listed for both screens.
want="${1:-landscape}"
base="$HOME/Pictures/Wallpapers/themes"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/wallpaper-shapes.tsv"   # path<TAB>mtime<TAB>L|P
mkdir -p "${cache%/*}"

# ImageMagick 7 (magick identify) or 6 (identify)
if command -v magick >/dev/null; then identify=(magick identify)
elif command -v identify >/dev/null; then identify=(identify)
else identify=(); fi

declare -A seen_mtime seen_shape
if [[ -f $cache ]]; then
    while IFS=$'\t' read -r p m s; do seen_mtime[$p]=$m; seen_shape[$p]=$s; done < "$cache"
fi

new_cache=""
declare -A dir_L dir_P dir_any    # per theme folder: its landscape / portrait / unknown images
while IFS= read -r f; do
    m=$(stat -c %Y "$f" 2>/dev/null) || continue
    if [[ ${seen_mtime[$f]:-} == "$m" ]]; then
        s=${seen_shape[$f]}
    elif (( ${#identify[@]} )); then
        read -r w h < <("${identify[@]}" -ping -format "%w %h\n" "${f}[0]" 2>/dev/null | head -n1)
        s=L; [[ -n $w && -n $h ]] && (( h > w )) && s=P
    else
        s=?
    fi
    new_cache+="$f"$'\t'"$m"$'\t'"$s"$'\n'
    d=${f#"$base"/}; d=${d%%/*}
    case $s in
        L) dir_L[$d]+="$f"$'\n' ;;
        P) dir_P[$d]+="$f"$'\n' ;;
        *) dir_any[$d]+="$f"$'\n' ;;
    esac
done < <(find -L "$base" -mindepth 2 -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) 2>/dev/null | sort)

(( ${#identify[@]} )) && printf '%s' "$new_cache" > "$cache.tmp" && mv -f "$cache.tmp" "$cache"

dirs="" files=""
while IFS= read -r d; do
    [[ -n $d ]] || continue
    if [[ $want == portrait ]]; then
        list=${dir_P[$d]:-${dir_L[$d]:-}}
    else
        list=${dir_L[$d]:-}
    fi
    list+=${dir_any[$d]:-}
    [[ -n $list ]] || continue
    dirs+="$d"$'\n'; files+=$list
done < <(printf '%s\n' "${!dir_L[@]}" "${!dir_P[@]}" "${!dir_any[@]}" | sort -u)

printf '%s' "$dirs"
echo "@@"
printf '%s' "$files"
