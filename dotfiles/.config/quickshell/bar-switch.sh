#!/usr/bin/env bash
# bar-switch.sh [bar2 | bar-vertical | bar-right | bar-top | bar-bottom | bar | toggle | start]
# Switches between the bars and remembers the choice.
#   bar2          the Island bar
#   bar-vertical  the new bar down the left edge
#   bar-right     the same bar down the right edge   (bar-vertical run with BAR_EDGE=right)
#   bar-top       the same bar along the top         (BAR_EDGE=top)
#   bar-bottom    the same bar along the bottom      (BAR_EDGE=bottom)
#   bar           whichever of the new bar's four places was used last
#   toggle        Island bar <-> the last of the other two
#   start         (re)start the remembered bar; used by autostart and relaunch.sh
# The bars' own switch buttons run this detached, so it survives the bar it closes.
set -u
base="$HOME/.config/quickshell"
layouts=(bar2 bar-vertical bar-right bar-top bar-bottom)
dir="${XDG_STATE_HOME:-$HOME/.local/state}/aneks"
state="$dir/active-bar"       # the layout in use
last="$dir/last-new-bar"      # bar-vertical or bar-top, whichever was used last
mkdir -p "$dir"

# One switch at a time (a double click shouldn't start two bars)
exec 9>"$dir/bar-switch.lock"
flock -n 9 || exit 0

current=$(cat "$state" 2>/dev/null)
[[ " ${layouts[*]} " == *" $current "* ]] || current=bar2
newbar=$(cat "$last" 2>/dev/null)
[[ " ${layouts[*]} " == *" $newbar "* && "$newbar" != bar2 ]] || newbar=bar-vertical

case "${1:-toggle}" in
    bar2|bar-vertical|bar-right|bar-top|bar-bottom) want=$1 ;;
    bar) want=$newbar ;;
    toggle) [ "$current" = bar2 ] && want=$newbar || want=bar2 ;;
    start) want=$current ;;
    *) echo "usage: bar-switch.sh [bar2|bar-vertical|bar-right|bar-top|bar-bottom|bar|toggle|start]" >&2; exit 2 ;;
esac

echo "$want" > "$state"
[ "$want" = bar2 ] || echo "$want" > "$last"

# Stop every bar, then start the chosen one fully detached
for b in bar2 bar-vertical; do qs kill -p "$base/$b" >/dev/null 2>&1; done
sleep 0.3
# (9>&- : the new bar mustn't inherit the lock, or the next switch would be ignored)
case "$want" in
    bar2)         dir_=bar2;         edge=left ;;
    bar-vertical) dir_=bar-vertical; edge=left ;;
    bar-right)    dir_=bar-vertical; edge=right ;;
    bar-top)      dir_=bar-vertical; edge=top ;;
    bar-bottom)   dir_=bar-vertical; edge=bottom ;;
esac
BAR_EDGE=$edge QT_QPA_PLATFORMTHEME=qt6ct setsid -f qs -p "$base/$dir_" >/dev/null 2>&1 < /dev/null 9>&-

if [ "${1:-toggle}" != start ]; then
    case "$want" in
        bar2) name="Island bar" ;;
        bar-vertical) name="Vertical bar" ;;
        bar-right) name="Right bar" ;;
        bar-top) name="Top bar" ;;
        bar-bottom) name="Bottom bar" ;;
    esac
    (sleep 1.5; notify-send -a "Bar" "Bar layout" "Switched to the $name") 9>&- &
fi
