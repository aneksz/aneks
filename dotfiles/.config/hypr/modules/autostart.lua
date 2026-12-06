hl.on("hyprland.start", function()
    -- 🌐 Step 1: Force systemd and DBus environments to synchronize thoroughly
    hl.exec_cmd("dbus-update-activation-environment --all")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP DBUS_SESSION_BUS_ADDRESS")
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("kitty --single-instance --start-as=hidden")
    hl.exec_cmd("elephant")
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("awww restore")
    hl.exec_cmd("hyprsunset")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("~/.config/hypr/scripts/homepod-volume.sh")
    hl.exec_cmd("quickshell -p ~/.config/quickshell/lock/shell.qml")
    hl.exec_cmd("~/.config/hypr/scripts/spotify-notify.sh")

    -- ⏳ Step 2: Handle standard delayed operations safely via explicit shell
    -- HyprGlass plugin, built by NixOS (nixos/modules/hyprglass.nix); hyprpm can't build on NixOS
    hl.exec_cmd("bash -c 'sleep 1.2 && hyprctl plugin load /etc/hypr/plugins/hyprglass.so'")
    hl.exec_cmd("bash -c 'sleep 1.2 && hyprctl plugin load /etc/hypr/plugins/hyprfocus.so'")
    hl.exec_cmd("bash -c 'sleep 1.2 && hyprctl plugin load /etc/hypr/plugins/scrolloverview.so'")
    -- Start whichever bar was chosen last (bar2 or bar-vertical; see quickshell/bar-switch.sh)
    hl.exec_cmd("bash -c 'sleep 4 && ~/.config/quickshell/bar-switch.sh start'")
  
end)
