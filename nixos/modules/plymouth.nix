{ pkgs, inputs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  nixPackages = inputs.nix-packages.packages.${system};

  # nixos-chase-glitch: the NixOS logo with a light chasing round the
  # snowflake, plus short glitch bursts. Settings (see the theme's README):
  # glitch = turns of the chase per glitch burst; height = logo height in px
  # (one size for both monitors: 530 is ~49% of 1080p, ~25% of 4K).
  #
  # Its script only draws on the first monitor, so swap in the multi-monitor
  # version (plymouth/nixos-chase-multihead.script), filling in the same two
  # values the theme's own build does.
  chase = (nixPackages.plymouth-nixos-chase-glitch.override {
    settings = { glitch = 2; height = 530; };
  }).overrideAttrs (old: {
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
      theme = "nixos-chase-glitch";        # plain version: "nixos-chase" (and nixPackages.plymouth-nixos-chase above)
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
