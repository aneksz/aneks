#!/usr/bin/env bash
# NetworkManager state for the vertical bar, as one line of JSON:
# {"device":"enp5s0","type":"ethernet","name":"Wired connection 1","signal":0,
#  "ip":"192.168.86.20/24","gateway":"192.168.86.1","vpn":"surfshark_wg"}
# Ethernet wins over Wi-Fi; VPN-type devices (WireGuard, tun) are reported separately.
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

device="" type="" name="" vpn=""
while IFS=: read -r dev typ state conn; do
    [[ $state == connected* ]] || continue
    case "$typ" in
        wireguard|tun|vpn) [ -z "$vpn" ] && vpn=${conn//\\:/:} ;;
        ethernet) if [ "$type" != ethernet ]; then device=$dev type=$typ name=${conn//\\:/:}; fi ;;
        wifi) [ -z "$device" ] && device=$dev type=$typ name=${conn//\\:/:} ;;
    esac
done < <(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device 2>/dev/null)

signal=0
if [ "$type" = wifi ]; then
    signal=$(nmcli -t -f IN-USE,SIGNAL device wifi 2>/dev/null | awk -F: '$1=="*"{print $2; exit}')
fi

ip="" gateway=""
if [ -n "$device" ]; then
    ip=$(nmcli -g IP4.ADDRESS device show "$device" 2>/dev/null | head -n1 | cut -d'|' -f1 | tr -d ' ')
    gateway=$(nmcli -g IP4.GATEWAY device show "$device" 2>/dev/null | head -n1)
fi

printf '{"device":"%s","type":"%s","name":"%s","signal":%d,"ip":"%s","gateway":"%s","vpn":"%s"}\n' \
    "$(esc "$device")" "$type" "$(esc "$name")" "${signal:-0}" "$ip" "$gateway" "$(esc "$vpn")"
