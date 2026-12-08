{
  hyprland,
  pkgs,
  lib,
  common,
  ...
}: let
  inherit (lib.generators) mkLuaInline;
  lua = lib.generators.toLua {};

  terminal = "ghostty";
  browser = "helium";
  scripts = "${common.dotfilesDir}/scripts";

  # hl.bind(keys, dispatcher[, opts]); `dispatcher` is a raw Lua expression.
  bind = keys: dispatcher: {_args = [keys (mkLuaInline dispatcher)];};
  exec = keys: cmd: bind keys "hl.dsp.exec_cmd(${lua cmd})";
  layoutMsg = keys: msg: bind keys "hl.dsp.layout(${lua msg})";

  pip = {tag = "pip";};
  showmethekey = {class = "^(showmethekey-gtk)$";};
in {
  wayland.windowManager.hyprland = {
    enable = true;
    systemd.enable = false;
    configType = "lua";
    package = hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
    settings = {
      monitor = {
        output = "";
        mode = "preferred";
        position = "auto";
        scale = 1.5;
      };

      config = {
        input = {
          kb_layout = "tr";
          kb_variant = "alt";
          kb_options = "compose:caps";
          repeat_rate = 60;
          repeat_delay = 300;
          numlock_by_default = true;
          sensitivity = 0.7; # tuned to approximate niri's cursor feel (range -1..1; was 0.9, too fast)
          natural_scroll = true;
          follow_mouse = 1;
          touchpad = {
            natural_scroll = true;
            scroll_factor = 0.4;
            # Apple Magic Trackpad: tap/click behaviour
            tap_to_click = true; # 1-finger tap = left click
            tap_button_map = "lrm"; # 1/2/3-finger tap = left/right/middle
            clickfinger_behavior = true; # physical press: 1/2/3 fingers = left/right/middle
            tap_and_drag = true; # tap-and-drag to select / move
            drag_lock = false;
          };
        };

        general = {
          gaps_in = 5;
          gaps_out = 8;
          layout = "master";
          no_focus_fallback = true;
        };

        binds = {
          window_direction_monitor_fallback = false;
        };

        decoration = {
          rounding = 10;
          rounding_power = 2;
          shadow = {
            enabled = true;
            range = 4;
            render_power = 3;
          };
          blur = {
            enabled = true;
            size = 3;
            passes = 2;
            vibrancy = 0.1696;
          };
        };

        animations.enabled = true;

        dwindle = {
          preserve_split = true;
        };

        master = {
          new_status = "slave";
          mfact = 0.60;
        };

        xwayland = {
          force_zero_scaling = true;
        };

        misc = {
          disable_hyprland_logo = true;
          disable_xdg_env_checks = true;
        };

        cursor = {
          no_hardware_cursors = true;
        };
      };

      curve = [
        {
          _args = [
            "myBezier"
            {
              type = "bezier";
              points = [[0.05 0.9] [0.1 1.05]];
            }
          ];
        }
        {
          _args = [
            "snappy"
            {
              type = "bezier";
              points = [[0.2 1.0] [0.3 1.0]];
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
          leaf = "fade";
          enabled = true;
          speed = 7;
          bezier = "default";
        }
        {
          leaf = "workspaces";
          enabled = true;
          speed = 3;
          bezier = "snappy";
          style = "slide";
        }
      ];

      # Order matters: later rules override earlier ones for the same effect.
      window_rule = [
        {
          match.class = "com.mitchellh.ghostty";
          scroll_touchpad = 0.2;
        }

        {
          match.title = "(Picture.?in.?[Pp]icture)";
          tag = "+pip";
        }
        {
          match = pip;
          float = true;
          pin = true;
          size = "600 338";
          keep_aspect_ratio = true;
          border_size = 0;
          opacity = "1 1";
          move = "(monitor_w-window_w-40) (monitor_h*0.04)";
        }

        {
          match = {
            float = false;
            focus = false;
          };
          opacity = "0.9 0.9";
        }
        {
          match.class = "com.mitchellh.ghostty";
          opacity = "0.95 0.90";
        }

        {
          match.class = "^(dev.noctalia.Noctalia)";
          float = true;
          size = "1200 850";
        }
        {
          match.class = ".blueman-manager-wrapped";
          float = true;
        }
        {
          match.class = "nemo";
          float = true;
          size = "1200 700";
        }
        {
          match.class = "^(com.onepassword.OnePassword)$";
          float = true;
          size = "1200 700";
        }
        {
          match.class = "org.pulseaudio.pavucontrol";
          float = true;
          size = "1000 450";
        }

        {
          match.class = "^(one.alynx.showmethekey)$";
          float = true;
        }
        {
          match = showmethekey;
          float = true;
          pin = true;
          no_shadow = true;
          move = "((monitor_w*1)-window_w-20) ((monitor_h*1)-window_h-20)";
        }
      ];

      layer_rule = {
        match.namespace = "^noctalia-backdrop$";
        blur = true;
        blur_popups = true;
        ignore_alpha = 0.5;
      };

      bind = [
        (exec "SUPER + Space" "noctalia msg panel-toggle launcher")
        (exec "SUPER + V" "noctalia msg panel-toggle clipboard")
        (exec "SUPER + SHIFT + CTRL + L" "noctalia msg session lock")

        (exec "XF86AudioMute" "noctalia msg volume-mute")
        (exec "XF86AudioLowerVolume" "noctalia msg volume-down")
        (exec "XF86AudioRaiseVolume" "noctalia msg volume-up")
        (exec "XF86AudioMicMute" "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle")

        (exec "XF86MonBrightnessUp" "noctalia msg brightness-up")
        (exec "XF86MonBrightnessDown" "noctalia msg brightness-down")

        (exec "XF86AudioPlay" "noctalia msg media toggle")
        (exec "XF86AudioNext" "noctalia msg media next")
        (exec "XF86AudioPrev" "noctalia msg media previous")

        (exec "SUPER + SHIFT + D" "noctalia msg theme-mode-toggle")
        (exec "SUPER + SHIFT + W" "noctalia msg panel-toggle wallpaper")
        (exec "SUPER + SHIFT + C" "noctalia msg panel-toggle control-center")
        (exec "SUPER + SHIFT + S" "noctalia msg settings-toggle")
        (exec "SUPER + SHIFT + Escape" "noctalia msg panel-toggle session")

        (exec "SUPER + Return" "uwsm-app -- ${terminal} +new-window")
        (bind "SUPER + TAB" ''hl.dsp.focus({ workspace = "e+1" })'')
        (bind "SUPER + SHIFT + TAB" ''hl.dsp.focus({ workspace = "e-1" })'')
        (exec "SUPER + B" "uwsm-app -- ${browser}")
        (bind "SUPER + Q" "hl.dsp.window.close()")
        (exec "SUPER + E" "uwsm-app -- nemo")
        (exec "SUPER + P" "uwsm-app -- 1password")
        (bind "SUPER + SHIFT + CTRL + M" "hl.dsp.exit()")

        # Scrolling-layout column controls (niri-parity)
        (layoutMsg "SUPER + R" "colresize +conf")
        (layoutMsg "SUPER + SHIFT + R" "colresize -conf")
        (bind "SUPER + F" ''hl.dsp.window.fullscreen({ mode = "maximized" })'')
        (layoutMsg "SUPER + minus" "colresize -0.1")
        (layoutMsg "SUPER + equal" "colresize +0.1")
        (bind "SUPER + SHIFT + minus" "hl.dsp.window.resize({ x = 0, y = -50, relative = true })")
        (bind "SUPER + SHIFT + equal" "hl.dsp.window.resize({ x = 0, y = 50, relative = true })")
        (layoutMsg "ALT + P" "consume_or_expel next")

        (exec "SUPER + SHIFT + CTRL + 3" "${scripts}/screenshot-full")
        (exec "SUPER + SHIFT + CTRL + 4" "${scripts}/screenshot-area")
        (exec "SUPER + SHIFT + CTRL + 5" "uwsm-app -- gpu-screen-recorder-gtk")

        # SUPER + h/l and SUPER + CTRL + R are bound in extraConfig.
        (bind "SUPER + j" ''hl.dsp.focus({ direction = "down" })'')
        (bind "SUPER + k" ''hl.dsp.focus({ direction = "up" })'')

        (bind "SUPER + SHIFT + H" ''hl.dsp.window.swap({ direction = "left" })'')
        (bind "SUPER + SHIFT + L" ''hl.dsp.window.swap({ direction = "right" })'')
        (bind "SUPER + SHIFT + K" ''hl.dsp.window.swap({ direction = "up" })'')
        (bind "SUPER + SHIFT + J" ''hl.dsp.window.swap({ direction = "down" })'')

        (layoutMsg "ALT + J" "togglesplit")
        (bind "ALT + V" "hl.dsp.window.float()")

        (bind "SUPER + mouse_down" ''hl.dsp.focus({ workspace = "e+1" })'')
        (bind "SUPER + mouse_up" ''hl.dsp.focus({ workspace = "e-1" })'')

        # Horizontal scroll = focus column left/right (scrolling layout)
        (layoutMsg "SUPER + mouse_left" "focus l")
        (layoutMsg "SUPER + mouse_right" "focus r")
        (layoutMsg "SUPER + SHIFT + mouse_down" "focus r")
        (layoutMsg "SUPER + SHIFT + mouse_up" "focus l")

        {
          _args = [
            "SUPER + mouse:272"
            (mkLuaInline "hl.dsp.window.drag()")
            {mouse = true;}
          ];
        }
        {
          _args = [
            "SUPER + mouse:273"
            (mkLuaInline "hl.dsp.window.resize()")
            {mouse = true;}
          ];
        }
      ];

      # Magic Trackpad: 3-finger horizontal swipe switches workspaces
      # (workspaces are a horizontal list here); vertical is unmapped.
      gesture = {
        fingers = 3;
        direction = "horizontal";
        action = "workspace";
      };
    };

    extraConfig = ''
      for i = 1, 5 do
        hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
        hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
      end

      -- Move focus left/right, or switch workspace when focus is already at
      -- the edge. An empty workspace only steps through existing workspaces.
      local function focus_or_workspace(direction, delta)
        return function()
          local workspace = hl.get_active_workspace()
          if workspace == nil or workspace.windows == 0 then
            hl.dispatch(hl.dsp.focus({ workspace = "e" .. delta }))
            return
          end

          local function active_address()
            local window = hl.get_active_window()
            return window and window.address
          end

          local before = active_address()
          hl.dispatch(hl.dsp.focus({ direction = direction }))
          if active_address() == before then
            hl.dispatch(hl.dsp.focus({ workspace = "r" .. delta }))
          end
        end
      end

      hl.bind("SUPER + h", focus_or_workspace("left", "-1"))
      hl.bind("SUPER + l", focus_or_workspace("right", "+1"))

      -- Cycle the tiling layout of the active workspace.
      local layouts = { "master", "dwindle", "scrolling" }

      hl.bind("SUPER + CTRL + R", function()
        local workspace = hl.get_active_workspace()
        if workspace == nil then
          return
        end

        local next_layout = layouts[1]
        for i, layout in ipairs(layouts) do
          if layout == workspace.tiled_layout then
            next_layout = layouts[i % #layouts + 1]
            break
          end
        end

        hl.workspace_rule({ workspace = tostring(workspace.id), layout = next_layout })
        hl.exec_cmd("notify-send -t 1500 Hyprland 'Layout: " .. next_layout .. "'")
      end)
    '';
  };
}
