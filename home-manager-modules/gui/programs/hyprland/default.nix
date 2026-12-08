{
  config,
  pkgs,
  osConfig,
  lib,
  ...
}: let
  mainMod = "SUPER";

  toLua = lib.generators.toLua {};
  luaInline = lib.generators.mkLuaInline;

  exec = cmd: luaInline "hl.dsp.exec_cmd(${toLua cmd})";
  dsp0 = name: luaInline "hl.dsp.${name}()";
  dspArgs = name: args: luaInline "hl.dsp.${name}(${args})";
  dspTable = name: table: dspArgs name (toLua table);

  modTokens = mods:
    lib.filter (s: s != "") (
      lib.splitString " " (builtins.replaceStrings ["_"] [" "] (lib.strings.trim mods))
    );

  keyString = mods: key: lib.concatStringsSep " + " (modTokens mods ++ [key]);

  bindKey = mods: key: dispatcher: {
    _args = [(keyString mods key) dispatcher];
  };

  bindKeyOpts = mods: key: dispatcher: opts: {
    _args = [(keyString mods key) dispatcher opts];
  };

  parseScalar = value:
    if value == "true"
    then true
    else if value == "false"
    then false
    else if builtins.match "^-?[0-9]+$" value != null
    then lib.toInt value
    else if builtins.match "^-?[0-9]+\\.[0-9]+$" value != null
    then lib.toFloat value
    else value;

  # osConfig.my.workspaces uses the hyprlang string form:
  #   "1,monitor:HDMI-A-1, persistence:true"
  parseWorkspaceRule = entry: let
    parts = lib.filter (p: p != "") (map lib.strings.trim (lib.splitString "," entry));
    workspace = builtins.head parts;
    fields = map (
      part: let
        kv = lib.splitString ":" part;
        rawKey = lib.strings.trim (builtins.head kv);
        rawValue = lib.strings.trim (lib.concatStringsSep ":" (builtins.tail kv));
        name =
          if rawKey == "persistence"
          then "persistent"
          else rawKey;
      in {
        inherit name;
        value = parseScalar rawValue;
      }
    ) (builtins.tail parts);
  in
    {inherit workspace;} // builtins.listToAttrs fields;

  monitors =
    map (
      m:
        if m.enabled
        then {
          output = m.name;
          mode = "${toString m.width}x${toString m.height}@${toString m.refreshRate}";
          position = "${toString m.x}x${toString m.y}";
          inherit (m) scale;
        }
        else {
          output = m.name;
          disabled = true;
        }
    )
    osConfig.my.monitors;
in {
  config = lib.mkIf osConfig.my.hyprland.enable {
    wayland.windowManager.hyprland = {
      enable = true;
      xwayland.enable = true;
      configType = "lua";

      settings = {
        config = {
          general = {
            gaps_in = 5;
            gaps_out = 10;
            border_size = 2;
            layout = "dwindle";
            allow_tearing = true;
          };

          decoration = {
            rounding = 10;
            blur = {
              enabled = true;
              size = 3;
              passes = 1;
              vibrancy = 0.1696;
            };
            shadow = {
              enabled = true;
              range = 4;
              render_power = 3;
            };
          };

          animations = {
            enabled = true;
          };

          input = {
            kb_layout = "us";
            follow_mouse = 1;
            sensitivity = 0;
            touchpad = {
              natural_scroll = true;
            };
          };

          master = {
            new_status = "master";
          };

          cursor = {
            no_hardware_cursors = true;
          };
        };

        monitor = monitors;

        workspace_rule = map parseWorkspaceRule osConfig.my.workspaces;

        device = [
          {
            name = "epic-mouse-v1";
            sensitivity = -0.5;
          }
        ];

        curve = [
          {
            _args = [
              "myBezier"
              {
                type = "bezier";
                points = [
                  [0.05 0.9]
                  [0.1 1.05]
                ];
              }
            ];
          }
        ];

        animation = [
          {
            leaf = "windows";
            enabled = true;
            speed = 7;
            bezier = "myBezier";
          }
          {
            leaf = "windowsOut";
            enabled = true;
            speed = 7;
            bezier = "default";
            style = "popin 80%";
          }
          {
            leaf = "border";
            enabled = true;
            speed = 10;
            bezier = "default";
          }
          {
            leaf = "borderangle";
            enabled = true;
            speed = 8;
            bezier = "default";
          }
          {
            leaf = "fade";
            enabled = true;
            speed = 7;
            bezier = "default";
          }
          {
            leaf = "workspaces";
            enabled = true;
            speed = 6;
            bezier = "default";
          }
        ];

        window_rule = [
          {
            name = "transparency";
            match = {
              class = "kitty";
            };
            opacity = 0.90;
          }
          {
            name = "steam-games";
            match = {
              class = "^(steam_app_.*|gamescope)$";
            };
            no_blur = true;
            no_shadow = true;
            rounding = 0;
            no_anim = true;
            no_dim = true;
            content = "game";
            immediate = true;
            idle_inhibit = "always";
            fullscreen = true;
          }
        ];

        bind = [
          (bindKeyOpts "CTRL" "HOME" (exec "${pkgs.pamixer}/bin/pamixer -i 10") {repeating = true;})
          (bindKeyOpts "CTRL" "END" (exec "${pkgs.pamixer}/bin/pamixer -d 10") {repeating = true;})
          (bindKeyOpts "CTRL" "Next" (exec "${pkgs.playerctl}/bin/playerctl previous") {repeating = true;})
          (bindKeyOpts "CTRL" "Prior" (exec "${pkgs.playerctl}/bin/playerctl next") {repeating = true;})

          (bindKeyOpts mainMod "mouse:272" (dsp0 "window.drag") {mouse = true;})
          (bindKeyOpts mainMod "mouse:273" (dsp0 "window.resize") {mouse = true;})

          (bindKey mainMod "Return" (exec "${pkgs.kitty}/bin/kitty --title Kitty ${pkgs.tmux}/bin/tmux && tmux set-environment EDITOR $EDITOR"))
          (bindKey mainMod "C" (dsp0 "window.close"))
          (bindKey mainMod "B" (exec "${pkgs.firefox}/bin/firefox "))
          (bindKey mainMod "Q" (dsp0 "exit"))
          (bindKey mainMod "M" (exec "systemctl suspend"))
          (bindKey mainMod "E" (exec "${pkgs.kitty}/bin/kitty --title Kitty ${pkgs.tmux}/bin/tmux -c ${pkgs.lf}/bin/lf"))
          (bindKey "${mainMod} SHIFT" "F" (dspTable "window.float" {action = "toggle";}))
          (bindKey mainMod "F" (dsp0 "window.fullscreen"))
          (bindKey mainMod "V" (exec ''${pkgs.cliphist}/bin/cliphist list | ags request clipboard-pick "$(cat)" | ${pkgs.cliphist}/bin/cliphist decode | ${pkgs.wl-clipboard}/bin/wl-copy''))
          (bindKey mainMod "P" (exec "ags toggle launcher"))
          (bindKey mainMod "D" (dsp0 "window.pseudo"))
          (bindKey mainMod "T" (dspArgs "layout" (toLua "togglesplit")))

          (bindKey mainMod "left" (dspTable "focus" {direction = "left";}))
          (bindKey mainMod "right" (dspTable "focus" {direction = "right";}))
          (bindKey mainMod "up" (dspTable "focus" {direction = "up";}))
          (bindKey mainMod "down" (dspTable "focus" {direction = "down";}))
          (bindKey mainMod "H" (dspTable "focus" {direction = "left";}))
          (bindKey mainMod "L" (dspTable "focus" {direction = "right";}))
          (bindKey mainMod "K" (dspTable "focus" {direction = "up";}))
          (bindKey mainMod "J" (dspTable "focus" {direction = "down";}))

          (bindKey mainMod "F1" (dspTable "focus" {workspace = 1;}))
          (bindKey mainMod "F1" (exec "${pkgs.firefox}/bin/firefox --new-window"))
          (bindKey mainMod "F2" (dspTable "focus" {workspace = 2;}))
          (bindKey mainMod "F2" (exec "${pkgs.kitty}/bin/kitty --title Kitty ${pkgs.tmux}/bin/tmux"))
          (bindKey mainMod "F3" (dspTable "focus" {workspace = 3;}))
          (bindKey mainMod "F3" (exec "${pkgs.firefox}/bin/firefox --new-window"))
          (bindKey mainMod "F4" (dspTable "focus" {workspace = 4;}))
          (bindKey mainMod "F4" (exec "${pkgs.dbeaver-bin}/bin/dbeaver"))
          (bindKey mainMod "F6" (dspTable "focus" {workspace = 6;}))
          (bindKey mainMod "F6" (exec "${pkgs.joplin-desktop}/bin/joplin-desktop"))
          (bindKey mainMod "F7" (dspTable "focus" {workspace = 7;}))
          (bindKey mainMod "F7" (exec "${pkgs.firefox}/bin/firefox -taskbar-tab d15a01c8-2c94-48fb-b68c-7c39d90299d6 -new-window https://mail.proton.me/u/8/inbox -profile ${config.home.homeDirectory}/.mozilla/firefox/kyle -container 0"))
          (bindKey "${mainMod} SHIFT" "F7" (exec "${pkgs.firefox}/bin/firefox -taskbar-tab 0d3d0b31-a5ea-4e57-9d56-a41dc1dcae87 -new-window https://outlook.cloud.microsoft/mail/ -profile ${config.home.homeDirectory}/.mozilla/firefox/kyle -container 0"))
          (bindKey mainMod "F8" (dspTable "focus" {workspace = 8;}))
          (bindKey mainMod "F8" (exec "${pkgs.firefox}/bin/firefox -taskbar-tab 0b58dce7-64bb-42fb-90b8-97001b79f643 -new-window https://teams.cloud.microsoft -profile ${config.home.homeDirectory}/.mozilla/firefox/kyle -container 0"))
          (bindKey mainMod "F9" (dspTable "focus" {workspace = 9;}))
          (bindKey mainMod "F9" (exec "${pkgs.firefox}/bin/firefox -taskbar-tab cfd63d87-bd5b-4a3d-8db1-f4b4836cf98e -new-window https://music.youtube.com/ -profile ${config.home.homeDirectory}/.mozilla/firefox/kyle -container 0"))
          (bindKey "${mainMod} SHIFT" "F9" (exec "${pkgs.firefox}/bin/firefox -taskbar-tab a4c886e6-f6ab-4498-a3dd-4cb2d58138af -new-window https://app.plex.tv/desktop/#!/ -profile ${config.home.homeDirectory}/.mozilla/firefox/kyle -container 0"))
          (bindKey "SUPER_SHIFT" "F11" (exec "systemctl reboot"))
          (bindKey "SUPER_SHIFT" "F12" (exec "systemctl poweroff"))
          (bindKey mainMod "F12" (exec "wallpaper-randomizer"))
          (bindKey "" "Print" (exec ''${pkgs.grim}/bin/grim -g "$(${pkgs.slurp}/bin/slurp)" - | ${pkgs.wl-clipboard}/bin/wl-copy''))
          (bindKey "SHIFT" "Print" (exec ''${pkgs.grim}/bin/grim -g "$(${pkgs.slurp}/bin/slurp)" - | ${pkgs.satty}/bin/satty --filename -''))

          (bindKey mainMod "1" (dspTable "focus" {workspace = 1;}))
          (bindKey mainMod "2" (dspTable "focus" {workspace = 2;}))
          (bindKey mainMod "3" (dspTable "focus" {workspace = 3;}))
          (bindKey mainMod "4" (dspTable "focus" {workspace = 4;}))
          (bindKey mainMod "5" (dspTable "focus" {workspace = 5;}))
          (bindKey mainMod "6" (dspTable "focus" {workspace = 6;}))
          (bindKey mainMod "7" (dspTable "focus" {workspace = 7;}))
          (bindKey mainMod "8" (dspTable "focus" {workspace = 8;}))
          (bindKey mainMod "9" (dspTable "focus" {workspace = 9;}))
          (bindKey mainMod "0" (dspTable "focus" {workspace = 10;}))
          (bindKey mainMod "mouse_down" (dspTable "focus" {workspace = "e+1";}))
          (bindKey mainMod "mouse_up" (dspTable "focus" {workspace = "e-1";}))

          (bindKey "${mainMod} SHIFT" "1" (dspTable "window.move" {workspace = 1;}))
          (bindKey "${mainMod} SHIFT" "2" (dspTable "window.move" {workspace = 2;}))
          (bindKey "${mainMod} SHIFT" "3" (dspTable "window.move" {workspace = 3;}))
          (bindKey "${mainMod} SHIFT" "4" (dspTable "window.move" {workspace = 4;}))
          (bindKey "${mainMod} SHIFT" "5" (dspTable "window.move" {workspace = 5;}))
          (bindKey "${mainMod} SHIFT" "6" (dspTable "window.move" {workspace = 6;}))
          (bindKey "${mainMod} SHIFT" "7" (dspTable "window.move" {workspace = 7;}))
          (bindKey "${mainMod} SHIFT" "8" (dspTable "window.move" {workspace = 8;}))
          (bindKey "${mainMod} SHIFT" "9" (dspTable "window.move" {workspace = 9;}))
          (bindKey "${mainMod} SHIFT" "0" (dspTable "window.move" {workspace = 10;}))

          (bindKey "CTRL" "Backslash" (exec "${pkgs.playerctl}/bin/playerctl play-pause"))

          (bindKey "" "XF86AudioRaiseVolume" (exec "${pkgs.pamixer}/bin/pamixer -i 10"))
          (bindKey "" "XF86AudioLowerVolume" (exec "${pkgs.pamixer}/bin/pamixer -d 10"))
          (bindKey "" "XF86AudioMicMute" (exec "pactl set-source-mute @DEFAULT_SOURCE@ toggle"))
          (bindKey "" "XF86AudioMute" (exec "${pkgs.pamixer}/bin/pamixer --default-source -t"))
          (bindKey "" "XF86AudioPlay" (exec "${pkgs.playerctl}/bin/playerctl play-pause"))
          (bindKey "" "XF86AudioNext" (exec "${pkgs.playerctl}/bin/playerctl next"))
          (bindKey "" "XF86AudioPrev" (exec "${pkgs.playerctl}/bin/playerctl previous"))
        ];
      };

      extraConfig = ''
        -- Present games directly as Wayland clients instead of through
        -- XWayland. Per-game override: PROTON_ENABLE_WAYLAND=0 %command%
        hl.env("PROTON_ENABLE_WAYLAND", "1")

        hl.on("hyprland.start", function()
          hl.exec_cmd("wallpaper-randomizer")
          hl.exec_cmd("hyprdim")
        end)
      '';
    };
  };
}
