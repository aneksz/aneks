#!/usr/bin/env bash
# speedlog.sh: a light speed check, run every 30 minutes by a systemd user
# timer (nixos/modules/speedlog.nix), to catch the Nest point's slowdowns.
#
# Each run downloads a fixed 50 MB file from Cloudflare's speed test and
# times it (a full Ookla test would move ~0.5 GB at these speeds), pings the
# gateway, reads the PC's cable link speed, and adds a line to
#   ~/.local/state/aneks/speedlog.csv   epoch,mbps,ping_ms,link_mbps
# The network card shows that as a chart and counts the slow ones. When a
# run comes in slow (and the one before wasn't), a notification says so.
set -u
SLOW_MBPS=${SLOW_MBPS:-150}          # under this counts as slow
BYTES=50000000
log="${XDG_STATE_HOME:-$HOME/.local/state}/aneks/speedlog.csv"
mkdir -p "$(dirname "$log")"

# the wired device in use, and its link speed (1000 = gigabit)
dev=$(ip route show default 2>/dev/null | awk '{for (i=1;i<NF;i++) if ($i=="dev") {print $(i+1); exit}}')
gw=$(ip route show default 2>/dev/null | awk '{print $3; exit}')
link=$(cat "/sys/class/net/$dev/speed" 2>/dev/null || echo "")
case "$link" in ''|-*) link="" ;; esac

# throughput: bytes per second over the whole download
bps=$(curl -s -o /dev/null --max-time 60 -w '%{speed_download}' "https://speed.cloudflare.com/__down?bytes=$BYTES" 2>/dev/null)
mbps=$(awk -v b="${bps:-0}" 'BEGIN { printf "%.1f", b * 8 / 1000000 }')

ping_ms=""
[ -n "$gw" ] && ping_ms=$(ping -c 3 -q -W 2 "$gw" 2>/dev/null | awk -F'/' '/^rtt|^round-trip/ {printf "%.1f", $5}')

# was the last run slow? (to tell only when it turns slow)
was_slow=0
if [ -s "$log" ]; then
    last=$(tail -n 1 "$log" | cut -d, -f2)
    awk -v m="${last:-0}" -v t="$SLOW_MBPS" 'BEGIN { exit !(m > 0 && m < t) }' && was_slow=1
fi

echo "$(date +%s),$mbps,${ping_ms},${link}" >> "$log"

# keep about 60 days (2,880 runs)
if [ "$(wc -l < "$log")" -gt 3000 ]; then
    tail -n 2880 "$log" > "$log.tmp" && mv "$log.tmp" "$log"
fi

slow=0
awk -v m="$mbps" -v t="$SLOW_MBPS" 'BEGIN { exit !(m > 0 && m < t) }' && slow=1
if [ "$slow" = 1 ] && [ "$was_slow" = 0 ]; then
    extra=""
    [ -n "$link" ] && [ "$link" -lt 1000 ] && extra=" (your PC's cable link is only $link Mbps)"
    notify-send -a "Network" -i network-wired "Internet is slow" \
        "Download measured $mbps Mbps$extra. Restarting the Nest point next to the PC usually fixes it."
fi
