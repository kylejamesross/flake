{pkgs, ...}: {
  imports = [
    ./programs/nh
    ./programs/shell
    ./programs/sops
    ./programs/steam
    ./programs/stylix
    ./programs/vm

    ./services/greetd
    ./services/keyd
    # ./services/nextcloud-autosync
    ./services/pipewire
    ./services/printing
    ./services/secrets
    ./services/sunshine
  ];

  programs = {
    dconf.enable = true;
    git.enable = true;
    nix-ld.enable = true;
  };

  xdg.portal = {
    enable = true;
    config.hyprland.default = ["hyprland" "gtk"];
    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
      xdg-desktop-portal-gtk
    ];
  };

  environment.systemPackages = with pkgs; [
    bash
    xdg-utils
    inetutils
    cifs-utils
    openconnect
    remmina
    wget
    nodejs_24
    appimage-run
  ];
}
