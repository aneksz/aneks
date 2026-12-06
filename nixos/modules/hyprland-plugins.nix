# HyprGlass (liquid-glass effect plugin for Hyprland), built by Nix.
#
# hyprpm doesn't work on NixOS: it tries to build Hyprland's headers into a
# normal Linux layout, which the read-only /nix/store doesn't have ("Headers
# missing"). Instead the plugin is built here against the exact Hyprland that
# nixpkgs ships, and linked to a fixed path that hyprland's autostart loads:
#   /etc/hypr/plugins/hyprglass.so
#
# When a nixpkgs update moves Hyprland to a new version, bump `rev` to the
# hyprglass commit pinned for it in hyprglass's hyprpm.toml (commit_pins),
# and set `hash` to lib.fakeHash once: the rebuild error prints the real one.
{ pkgs, lib, ... }:
let
  hyprglass = pkgs.hyprlandPlugins.mkHyprlandPlugin (finalAttrs: {
    pluginName = "hyprglass";
    version = "1.2.0"; # pinned for Hyprland 0.57.2

    src = pkgs.fetchFromGitHub {
      owner = "hyprnux";
      repo = "hyprglass";
      rev = "56714382e7ee6a46826bc8586f6d68b662c60c8a";
      hash = "sha256-yWfeuLNVhoLYDmrFrZ8YDoHSFObwvKoplwHvTulPWTs=";
    };

    nativeBuildInputs = [ pkgs.wayland-scanner ];
    buildInputs = [ pkgs.pixman pkgs.libdrm pkgs.wayland ];

    # No .git in the source, so tell it its version (shown by `hyprctl plugin list`)
    makeFlags = [ "HYPRGLASS_VERSION=${finalAttrs.version}" ];

    installPhase = ''
      runHook preInstall
      install -Dm755 hyprglass.so $out/lib/libhyprglass.so
      runHook postInstall
    '';

    meta = {
      description = "Liquid Glass inspired blur and refraction for Hyprland";
      homepage = "https://github.com/hyprnux/hyprglass";
      license = lib.licenses.bsd3;
    };
  });
in
{
  environment.etc."hypr/plugins/hyprglass.so".source = "${hyprglass}/lib/libhyprglass.so";
  environment.etc."hypr/plugins/hyprfocus.so".source = "${pkgs.hyprlandPlugins.hyprfocus}/lib/libhyprfocus.so";
}

