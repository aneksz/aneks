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

  # Scroll Overview: scrollable workspace overview (SUPER+G, see plugins.lua).
  # No release pinned for Hyprland 0.57.x yet in its hyprpm.toml; main was
  # updated for the 0.57 API, so this tracks a main commit. Bump `rev` (and
  # reset `hash` to lib.fakeHash once) when Hyprland updates.
  scrolloverview = pkgs.hyprlandPlugins.mkHyprlandPlugin (finalAttrs: {
    pluginName = "scrolloverview";
    version = "0-unstable-2026-12-02";

    src = pkgs.fetchFromGitHub {
      owner = "yayuuu";
      repo = "hyprland-scroll-overview";
      rev = "3f8df16649dc13ddf6015003f05c6739704f69d0";
      hash = "sha256-qDglf+W130IiLabvhaz6R0acai5+Wcg3lkxKy26RDZ0=";
    };

    buildInputs = [ pkgs.lua5_4 ];
    enableParallelBuilding = true;
    dontUseCmakeConfigure = true;

    # Same steps as the plugin's own flake: make, then install as lib*.so
    buildPhase = ''
      runHook preBuild
      export SCROLLOVERVIEW_BUILD_VERSION="${finalAttrs.version}"
      make all
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      install -Dm755 scrolloverview.so $out/lib/libscrolloverview.so
      runHook postInstall
    '';

    meta = {
      description = "Scrollable workspace overview for Hyprland";
      homepage = "https://github.com/yayuuu/hyprland-scroll-overview";
      license = lib.licenses.bsd3;
    };
  });
in
{
  environment.etc."hypr/plugins/hyprglass.so".source = "${hyprglass}/lib/libhyprglass.so";
  environment.etc."hypr/plugins/scrolloverview.so".source = "${scrolloverview}/lib/libscrolloverview.so";
  environment.etc."hypr/plugins/hyprfocus.so".source = "${pkgs.hyprlandPlugins.hyprfocus}/lib/libhyprfocus.so";
}

