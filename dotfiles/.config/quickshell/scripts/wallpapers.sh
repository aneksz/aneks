#!/usr/bin/env bash
# wallpapers.sh <landscape|portrait> [themes|free]
# Lists theme wallpapers for the pickers in both bars, from
# ~/Pictures/Wallpapers/themes/<theme>/ (the same folders apply-theme.sh uses).
# Prints the theme folders that have at least one matching image, then "@@",
# then the matching images. Taller-than-wide images are "portrait" (DP-3),
# everything else "landscape" (DP-1). A theme with no portrait images shows
# its landscape ones under portrait instead, so every theme is listed there.
# Each image's shape is measured once with ImageMagick and cached by
# modification time, so later runs only measure new or changed files.
# Without ImageMagick every image is listed for both screens.
#
# It also keeps small thumbnails for the pickers' tiles in
# ~/.cache/wallpaper-thumbs/<theme>/<file>.jpg, made in the background for
# new or changed images (the pickers fall back to the full image until then).
#
# With "free" it lists ~/Pictures/Wallpapers/free instead (pictures for the
# wallpaper-coloured theme): images straight in it, plus any subfolders,
# thumbnails in ~/.cache/wallpaper-thumbs-free. These are listed newest
# first (by modification time), across all its folders, so new downloads are
# at the top; theme wallpapers stay in name order.
source=themes
[[ ${2:-} == free || ${3:-} == free ]] && source=free
base="$HOME/Pictures/Wallpapers/$source"
thumbs="$HOME/.cache/wallpaper-thumbs"
[[ $source == free ]] && thumbs+="-free"

# ImageMagick 7 (magick) or 6 (identify / convert)
if command -v magick >/dev/null; then identify=(magick identify); convert=(magick)
elif command -v identify >/dev/null; then identify=(identify); convert=(convert)
else identify=(); convert=(); fi

# Background mode: make the thumbnails listed (one path per line) in file $2
if [[ ${1:-} == --thumbs ]]; then
    exec 9>"$thumbs/.lock"
    flock -n 9 || { rm -f "$2"; exit 0; }    # another run is already on it
    while IFS= read -r f; do
        t="$thumbs/${f#"$base"/}.jpg"
        mkdir -p "${t%/*}"
        "${convert[@]}" "${f}[0]" -auto-orient -thumbnail "480x480^" -quality 82 "$t.part.jpg" 2>/dev/null \
            && mv -f "$t.part.jpg" "$t"
    done < "$2"
    rm -f "$2"
    exit 0
fi

want="${1:-landscape}"
# path<TAB>mtime<TAB>L|P, one file per folder: each run rewrites its cache
# with only what it found, so a shared one lost the other folder's shapes
cache="${XDG_CACHE_HOME:-$HOME/.cache}/wallpaper-shapes.tsv"
[[ $source == free ]] && cache="${cache%.tsv}-free.tsv"
mkdir -p "${cache%/*}"

declare -A seen_mtime seen_shape
if [[ -f $cache ]]; then
    while IFS=$'\t' read -r p m s; do seen_mtime[$p]=$m; seen_shape[$p]=$s; done < "$cache"
fi

new_cache="" need_thumbs="" order=()
declare -A dir_L dir_P dir_any    # per theme folder: its landscape / portrait / unknown images
# find prints each file's modification time with it (one process for all)
while IFS=$'\t' read -r m f; do
    m=${m%%.*}
    t="$thumbs/${f#"$base"/}.jpg"
    [[ -f $t && ! $f -nt $t ]] || need_thumbs+="$f"$'\n'
    if [[ ${seen_mtime[$f]:-} == "$m" ]]; then
        s=${seen_shape[$f]}
    elif (( ${#identify[@]} )); then
        read -r w h < <("${identify[@]}" -ping -format "%w %h\n" "${f}[0]" 2>/dev/null | head -n1)
        s=L; [[ -n $w && -n $h ]] && (( h > w )) && s=P
    else
        s=?
    fi
    new_cache+="$f"$'\t'"$m"$'\t'"$s"$'\n'
    order+=("$f")
    d=${f#"$base"/}
    [[ $d == */* ]] && d=${d%%/*} || d="."    # "." = straight in the folder (free only)
    case $s in
        L) dir_L[$d]+="$f"$'\n' ;;
        P) dir_P[$d]+="$f"$'\n' ;;
        *) dir_any[$d]+="$f"$'\n' ;;
    esac
done < <(find -L "$base" -mindepth $([[ $source == free ]] && echo 1 || echo 2) -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) \
           -not -path "*/.*" -printf '%T@\t%p\n' 2>/dev/null \
           | if [[ $source == free ]]; then sort -t $'\t' -k1,1gr -k2; else sort -t $'\t' -k2; fi)

# Missing thumbnails: made by a detached copy of this script, so the list
# below comes back straight away
if [[ -n $need_thumbs ]] && (( ${#convert[@]} )); then
    mkdir -p "$thumbs"
    todo=$(mktemp "$thumbs/.todo.XXXXXX")
    printf '%s' "$need_thumbs" > "$todo"
    setsid -f "$0" --thumbs "$todo" "$source" </dev/null >/dev/null 2>&1
fi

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
    [[ $d == . ]] || dirs+="$d"$'\n'
    files+=$list
done < <(printf '%s\n' "${!dir_L[@]}" "${!dir_P[@]}" "${!dir_any[@]}" | sort -u)

# free: the chosen files again, in newest-first order rather than by folder
if [[ $source == free ]]; then
    declare -A pick
    while IFS= read -r f; do [[ -n $f ]] && pick[$f]=1; done <<< "$files"
    files=""
    for f in "${order[@]}"; do [[ -n ${pick[$f]:-} ]] && files+="$f"$'\n'; done
fi

printf '%s' "$dirs"
echo "@@"
printf '%s' "$files"
