{
  lib,
  config,
  ...
}: {
  options.my.sunshine.enable = lib.mkEnableOption "Whether to enable sunshine";

  config = lib.mkIf config.my.sunshine.enable {
    # Sunshine emulates Moonlight controllers through /dev/uhid. The package
    # ships a modules-load.d file, but NixOS only applies those from packages
    # listed in systemd.packages, so load the module explicitly.
    boot.kernelModules = ["uhid"];

    services.sunshine = {
      enable = true;
      autoStart = true;
      # Only the kms capture backend needs CAP_SYS_ADMIN. We capture with wlr,
      # so keeping it would only add privileges to a network-facing daemon.
      capSysAdmin = false;
      openFirewall = true;
      settings = {
        output_name = "HDMI-A-1";

        # Be explicit instead of relying on capture/encoder autodetection.
        capture = "wlr";
        encoder = "vaapi";

        # This desktop has two AMD GPUs: the RX 9060 XT (renderD128) and the
        # Radeon 610M iGPU (renderD129). Pin capture and encode to the dGPU so
        # Sunshine never falls back to the much slower iGPU (which also lacks
        # an AV1 encoder).
        adapter_name = "/dev/dri/renderD128";

        # FEC is pure overhead on a wired LAN (default is 20%). Raise this back
        # to 20 if the client is on lossy Wi-Fi.
        fec_percentage = 10;

        # Stop hypridle while a client is connected so it cannot lock or
        # suspend in the middle of a stream. Desktop streams have no game
        # window to inhibit idle, so the 300s/380s listeners would otherwise
        # fire during an idle-looking stream.
        global_prep_cmd = ''[{"do":"systemctl --user stop hypridle","undo":"systemctl --user start hypridle"}]'';
      };
    };
  };
}
