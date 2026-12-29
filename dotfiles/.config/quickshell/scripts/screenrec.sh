#!/usr/bin/env bash
# screenrec.sh: screen recording that outlives the bar.
#
#   screenrec.sh start <screen|region|window> <monitor> <audio> <file>
#       audio: "default_output", "default_input", "default_output|default_input" or ""
#   screenrec.sh stop
#
# The bar (services/Capture.qml) starts this in its own session (setsid), so
# a bar restart (switching themes) doesn't take the recording with it. While
# recording, $XDG_RUNTIME_DIR/screenrec.state holds "pid start-epoch file";
# the bar reads that for the red button and the timer, and a restarted bar
# picks it up again. When the recording ends this sends the notification.
set -u
state="${XDG_RUNTIME_DIR:-/tmp}/screenrec.state"
errlog="${XDG_RUNTIME_DIR:-/tmp}/screenrec.err"

running() {
    [ -s "$state" ] || return 1
    local pid; pid=$(cut -d' ' -f1 "$state")
    [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null
}

case "${1:-}" in
stop)
    # SIGINT: gpu-screen-recorder finishes writing the file, then exits
    running && kill -INT "$(cut -d' ' -f1 "$state")"
    exit 0
    ;;
start)
    mode=${2:-screen}; mon=${3:-}; audio=${4:-}; file=${5:-}
    running && exit 0                       # one at a time
    [ -n "$file" ] || file="$HOME/Videos/Recordings/Recording_$(date +%Y-%m-%d_%H-%M-%S).mp4"
    mkdir -p "$(dirname "$file")"
    case "$mode" in
        region)
            r=$(slurp -f '%wx%h+%x+%y') || exit 0   # Esc: no recording, no fuss
            target=(-w region -region "$r") ;;
        window) target=(-w portal) ;;
        *)      target=(-w "${mon:-screen}") ;;
    esac
    args=("${target[@]}" -f 60 -k auto -c mp4)
    [ -n "$audio" ] && args+=(-a "$audio")
    # job control on: otherwise bash starts background programs ignoring
    # SIGINT, the signal the recorder needs to finish the file and stop
    set -m
    gpu-screen-recorder "${args[@]}" -o "$file" 2>"$errlog" &
    pid=$!
    set +m
    echo "$pid $(date +%s) $file" > "$state"
    wait "$pid"; code=$?
    rm -f "$state"
    # 0: stopped normally; 130 / 2: stopped with SIGINT
    if [ "$code" = 0 ] || [ "$code" = 130 ] || [ "$code" = 2 ]; then
        notify-send -a "Screen recorder" -i video-x-generic "Recording saved" "${file/#$HOME/\~}"
    else
        why=$(tail -n 1 "$errlog" 2>/dev/null)
        notify-send -u critical -a "Screen recorder" -i dialog-error "Recording failed" \
            "${why:-gpu-screen-recorder exited with $code}"
    fi
    ;;
*)
    echo "usage: screenrec.sh start <screen|region|window> <monitor> <audio> <file> | stop" >&2
    exit 2
    ;;
esac
