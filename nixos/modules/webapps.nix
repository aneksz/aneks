# Web apps, the Omarchy way: sites in their own windows (Chromium's app mode,
# no tabs or address bar), each with a launcher entry, icon and window class.
# Firefox stays the main browser; web apps use ungoogled-chromium with its
# own profile (~/.local/share/webapps/chromium).
#
#   webapp add "YouTube Music" music.youtube.com
#   webapp list
#   webapp remove "YouTube Music"
{ pkgs, ... }:

let
  webapp = pkgs.writeShellApplication {
    name = "webapp";
    runtimeInputs = with pkgs; [ ungoogled-chromium curl imagemagick desktop-file-utils gnused coreutils ];
    text = builtins.readFile ./webapps/webapp.sh;
  };
in
{
  environment.systemPackages = [ pkgs.ungoogled-chromium webapp ];
}
