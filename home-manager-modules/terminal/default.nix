{
  pkgs,
  lib,
  inputs,
  system,
  ...
}: {
  imports = [
    ./programs/direnv
    ./programs/fish
    ./programs/git
    ./programs/lazygit
    ./programs/nixvim
    ./programs/pi-coding-agent
    ./programs/tmux
    ./programs/yazi
    ./scripts
  ];

  programs = {
    bat.enable = true;
    btop.enable = true;
    eza.enable = true;
    fastfetch.enable = true;
    fd.enable = true;
    fzf.enable = true;
    jq.enable = true;
    ripgrep.enable = true;
    starship.enable = true;
    tealdeer.enable = true;
    zoxide.enable = true;
    bash.enable = true;
  };

  home = {
    packages = with pkgs; [
      abcde
      dust
      ffmpeg
      imagemagick
      meld
      p7zip
      poppler
      sops
      tig
      samba
      wl-clipboard
      inputs.astal.packages.${system}.io
    ];

    activation.createHomeDirectories = lib.mkAfter ''
      mkdir -p "$HOME/.ssh"
      mkdir -p "$HOME/downloads"
    '';
    file.".ssh/id_ed25519.pub".source = ./files/id_ed25519.pub;
    file.".ssh/authorized_keys".source = ./files/id_ed25519.pub;
  };
}
