{ pkgs, inputs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;

  # nixos-chase: the NixOS logo with a light chasing round the snowflake.
  # Its script only draws on the first monitor, so swap in the multi-monitor
  # version (plymouth/nixos-chase-multihead.script), filling in the same two
  # values the theme's own build does.
  chase = inputs.nix-packages.packages.${system}.plymouth-nixos-chase.overrideAttrs (old: {
    postFixup = (old.postFixup or "") + ''
      for themedir in $out/share/plymouth/themes/*; do
        name=$(basename "$themedir")
        frames=$(ls "$themedir"/frame-*.png | wc -l)
        ticks=$(sed -n 's/^ticks_per_frame = \([0-9]*\);/\1/p' "$themedir/$name.script")
        sed -e "s/FRAME_COUNT_PLACEHOLDER/$frames/" -e "s/TICKS_PER_FRAME_PLACEHOLDER/$ticks/" \
          ${./plymouth/nixos-chase-multihead.script} > "$themedir/$name.script"
      done
    '';
  });

  # Previous theme; to go back, use it below with theme = "seamless-asahi"
  seamless = inputs.seamless-asahi-plymouth.packages.${system}.default;
in {
  boot = {
    plymouth = {
      enable = true;
      theme = "nixos-chase";
      themePackages = [ chase ];
      extraConfig = ''
        DeviceScale=1
      '';
    };
    kernelParams = [ "quiet" "splash" ];
  };

  # Keep the splash up a few seconds longer at boot. It only appears once the
  # NVIDIA driver is ready, and otherwise lasts a second or two, depending on
  # the boot; the 4K monitor (DP-1) needs ~2-3 s to show a picture, so it often
  # missed it entirely. greetd waits for Plymouth to finish, so login comes
  # this much later. Shutdown/reboot don't use this service.
  systemd.services.plymouth-quit.serviceConfig.ExecStartPre = [ "${pkgs.coreutils}/bin/sleep 3" ];
}
