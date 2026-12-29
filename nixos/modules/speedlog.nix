{ pkgs, ... }:

# A light speed check every 30 minutes, to catch the Nest point's
# slowdowns (dotfiles/.config/quickshell/scripts/speedlog.sh). Each run
# downloads 50 MB and logs it to ~/.local/state/aneks/speedlog.csv; the
# network card shows the history, and a notification says when it turns slow.
#   systemctl --user start speedlog     run one now
#   systemctl --user list-timers        when the next one is
{
  systemd.user.services.speedlog = {
    description = "Log internet speed";
    path = with pkgs; [ bash curl iproute2 iputils gawk coreutils libnotify ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash %h/.config/quickshell/scripts/speedlog.sh";
    };
  };

  systemd.user.timers.speedlog = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "5min";
      OnUnitActiveSec = "30min";
      RandomizedDelaySec = "2min";
    };
  };
}
