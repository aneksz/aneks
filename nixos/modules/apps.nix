{ pkgs, inputs, ... }:

{
  programs.localsend.enable = true;
  programs.steam.enable = true;     # also installs Steam itself
  programs.vlc.enable = true;
  # The command-line recorder the bar's capture card uses, set up so it can
  # capture the screen directly (the GTK app below is the same recorder
  # with a window)
  programs.gpu-screen-recorder.enable = true;
  programs.neovim.enable = true;
  programs.openvpn3.enable = true;
  programs.thunar.enable = true;


  # Lets Mason's downloaded language servers (Neovim) run
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    # Apps
    caffeine-ng
    cliamp
    ghostty
    gpu-screen-recorder-gtk
    image-roll
    imv
    irssi
    kitty
    libreoffice
    luciole
    nautilus
    nwg-look
    # Vencord from nixpkgs instead of Vesktop downloading its own copy: no
    # "Vencord has been updated, click to restart" on every launch, and
    # Vencord updates arrive with system updates instead
    (vesktop.override { withSystemVencord = true; })
    vm-curator
    vscodium
    zapzap

    # Theming
    bibata-cursors
    pywalfox-native
    spicetify-cli

    # Command-line tools
    curl
    fd
    gh
    git
    lazygit
    ookla-speedtest
    psmisc
    ripgrep
    unzip
    wget
    wireguard-tools

    # Neovim / development
    gcc
    gnumake
    nodejs
    python3
    tree-sitter
  ];
}