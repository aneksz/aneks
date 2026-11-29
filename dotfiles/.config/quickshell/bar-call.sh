#!/usr/bin/env bash
# bar-call.sh <target> <function> [args...]
# Sends a Quickshell IPC call to whichever bar is running, so one keybind
# works with both bar-vertical and bar2. If both are running, bar-vertical
# gets it. Both bars use the same target names (launcher, power, caps_osd,
# bluetooth, clipboard ...); a target one bar lacks just does nothing.
#   e.g. bar-call.sh launcher toggle
#        bar-call.sh power toggle
set -u
base="$HOME/.config/quickshell"
for bar in bar-vertical bar2; do
    # a running bar: "qs -p .../bar2" or "quickshell -p .../bar2/shell.qml"
    # (not bar2-something, and not another "qs ipc ..." call passing through)
    if pgrep -af "quickshell/$bar" | grep -v " ipc " | grep -Eq "quickshell/$bar(/shell\.qml|/)?( |\$)"; then
        exec qs ipc -p "$base/$bar" call "$@"
    fi
done
echo "bar-call.sh: no bar is running" >&2
exit 1
