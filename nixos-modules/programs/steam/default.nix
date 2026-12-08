{
  lib,
  config,
  pkgs,
  ...
}: {
  options.my.steam.enable = lib.mkEnableOption "Whether to enable steam";

  config = lib.mkIf config.my.steam.enable {
    programs = {
      steam = {
        enable = true;
        gamescopeSession.enable = true;
        remotePlay.openFirewall = true;
        extraCompatPackages = [pkgs.proton-ge-bin];
      };
      gamemode.enable = true;
    };
  };
}
