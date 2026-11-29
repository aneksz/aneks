#!/usr/bin/env bash
# bar-switch.sh [bar2 | bar-vertical | toggle | start]
# Switches between the two Quickshell bars and remembers the choice.
#   bar2 / bar-vertical  switch to that bar
#   toggle               switch to the other one
#   start                (re)start the remembered bar; used by autostart and relaunch.sh
# The bars' own switch buttons run this detached, so it survives the bar it closes.
set -u
base="$HOME/.config/quickshell"
bars=(bar2 bar-vertical)
state="${XDG_STATE_HOME:-$HOME/.local/state}/aneks/active-bar"
mkdir -p "$(dirname "$state")"

# One switch at a time (a double click shouldn't start two bars)
exec 9>"$(dirname "$state")/bar-switch.lock"
flock -n 9 || exit 0

current=$(cat "$state" 2>/dev/null)
[[ " ${bars[*]} " == *" $current "* ]] || current=bar2

case "${1:-toggle}" in
    bar2|bar-vertical) want=$1 ;;
    toggle) [ "$current" = bar2 ] && want=bar-vertical || want=bar2 ;;
    start) want=$current ;;
    *) echo "usage: bar-switch.sh [bar2|bar-vertical|toggle|start]" >&2; exit 2 ;;
esac

echo "$want" > "$state"

# Stop every bar, then start the chosen one fully detached
for b in "${bars[@]}"; do qs kill -p "$base/$b" >/dev/null 2>&1; done
sleep 0.3
# (9>&- : the new bar mustn't inherit the lock, or the next switch would be ignored)
QT_QPA_PLATFORMTHEME=qt6ct setsid -f qs -p "$base/$want" >/dev/null 2>&1 < /dev/null 9>&-

if [ "${1:-toggle}" != start ]; then
    [ "$want" = bar2 ] && name="Horizontal bar" || name="Vertical bar"
    (sleep 1.5; notify-send -a "Bar" -i view-dual "Bar layout" "Switched to the $name") 9>&- &
fi
