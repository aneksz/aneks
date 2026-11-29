#!/usr/bin/env bash
# Restart the bar (works on NixOS and Arch): whichever one was chosen last,
# bar2 or bar-vertical (see ~/.config/quickshell/bar-switch.sh)
exec ~/.config/quickshell/bar-switch.sh start
