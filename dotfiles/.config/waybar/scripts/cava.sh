export PATH=$PATH:/usr/bin:/usr/local/bin
export XDG_RUNTIME_DIR=/run/user/$(id -u)

# Each copy gets its own pipe and config (named after its process id) and
# stops only its own cava: copies left over from a bar that was killed used
# to share /tmp/cava_fifo, and their cleanup deleted the new bar's pipe and
# killed every cava, so the visualiser stopped after a restart.
RUN="${XDG_RUNTIME_DIR:-/tmp}"
FIFO="$RUN/cava-$$.fifo"
CONFIG="$RUN/cava-$$.conf"
cava_pid=""

# Consecutive genuinely-silent readings before reporting "not playing".
# A corked/paused sink-input can stay registered indefinitely with no
# real sound, which caused the old pactl-gated start/stop approach to
# flicker (relaunch cava the instant it detected silence and stopped).
# Running cava continuously and deciding "playing" purely from the
# actual values sidesteps that entirely. Tune this against your own
# track-to-track transition gaps.
SILENCE_THRESHOLD=60

cleanup() {
    [ -n "$cava_pid" ] && kill "$cava_pid" 2>/dev/null
    rm -f "$FIFO" "$CONFIG"
}
trap cleanup EXIT
# the bar going away closes our output: stop then (and clean up) rather
# than keep a cava running for nobody
trap 'exit 0' PIPE HUP TERM INT

rm -f "$FIFO" "$CONFIG"
mkfifo "$FIFO"

cat > "$CONFIG" <<EOF
[general]
bars = 16
autosens = 1
overshoot = 14
sensitivity = 149
[input]
method = pulse
source = auto
[output]
method = raw
raw_target = $FIFO
data_format = ascii
ascii_max_range = 100
bar_delimiter = 59
EOF

# Run once, continuously - no more start/stop cycling based on pactl
cava -p "$CONFIG" >/dev/null 2>&1 &
cava_pid=$!

silence_count=0

while read -r line; do
    [ -z "$line" ] && continue

    values=${line%;}
    values=${values//;/,}

    # Sum the bar values to detect genuine silence
    IFS=',' read -ra vals <<< "$values"
    sum=0
    for v in "${vals[@]}"; do
        sum=$((sum + v))
    done

    if (( sum == 0 )); then
        ((silence_count++))
    else
        silence_count=0
    fi

    if (( silence_count >= SILENCE_THRESHOLD )); then
        printf '{"values": [%s], "playing": false}\n' "$values"
    else
        printf '{"values": [%s], "playing": true}\n' "$values"
    fi
done < "$FIFO"
