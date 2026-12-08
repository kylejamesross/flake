{
  pkgs,
  inputs,
  user,
  ...
}: {
  imports = [
    ./options
    ./bootloader
    ./flatpak
  ];

  users.users.${user} = {
    isNormalUser = true;
    extraGroups = ["wheel"];
  };

  time.timeZone = "America/Edmonton";

  i18n.defaultLocale = "en_US.UTF-8";

  nix = {
    settings = {
      auto-optimise-store = true;
      substituters = [
        "https://nix-community.cachix.org"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
    package = pkgs.nixVersions.latest;
    registry.nixpkgs.flake = inputs.nixpkgs;
    extraOptions = ''
      experimental-features = nix-command flakes
      keep-outputs          = true
      keep-derivations      = true
    '';
  };

  nixpkgs.config = {
    allowUnfree = true;
  };

  system = {
    stateVersion = "22.05";
  };

  console = {
    font = "Lat2-Terminus16";
    keyMap = "us";
  };

  security = {
    sudo.wheelNeedsPassword = true;
    rtkit.enable = true;
    polkit.enable = true;
  };

  fonts.packages = with pkgs; [
    carlito
    vegur
    source-code-pro
    font-awesome
    corefonts
    noto-fonts
    noto-fonts-color-emoji
    pkgs.nerd-fonts.jetbrains-mono
  ];

  networking = {
    firewall = {
      enable = true;
      allowedTCPPorts = [1716];
      allowedUDPPortRanges = [
        {
          from = 1714;
          to = 1764;
        }
      ];
    };
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
}
