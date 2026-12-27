{
  den.aspects.graphical.provides.to-users.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:

    let
      bar = import ./_signals.nix;
      colors = config.lib.stylix.colors;
      hint = actions: "\n\n<small>${actions}</small>";

      tailscaleStatus = pkgs.writeShellApplication {
        name = "waybar-tailscale";
        runtimeInputs = [
          pkgs.jq
          pkgs.tailscale
        ];
        text = ''
          hint=${lib.escapeShellArg (hint "Left: status · Right: refresh")}
          show() {
            jq -c --arg show "$1" 'if (.class == "connected") == ($show == "connected") then . else {text: ""} end'
          }
          if ! status=$(tailscale status --json 2>/dev/null); then
            jq -nc --arg hint "$hint" '{text: "󰖂", class: "stopped", tooltip: ("Tailscale is not answering" + $hint)}' | show "$1"
            exit 0
          fi
          jq -c --arg hint "$hint" '
            (.BackendState) as $state
            | ([.Peer // {} | .[] | select(.ExitNode)] | first | .HostName) as $exit
            | ([.Peer // {} | .[] | select(.Online)] | length) as $online
            | if $state != "Running" then
                {text: "󰖂", class: "stopped", tooltip: ("Tailscale: \($state)" + $hint)}
              elif $exit then
                {text: "󰖂", class: "exit-node", tooltip: ("Tailscale through exit node \($exit)\n\($online) peers online" + $hint)}
              else
                {text: "󰖂", class: "connected", tooltip: ("Tailscale connected as \(.Self.HostName) (\(.Self.TailscaleIPs[0]))\n\($online) peers online" + $hint)}
              end' <<<"$status" | show "$1"
        '';
      };

      remoteSessions = pkgs.writeShellApplication {
        name = "waybar-remote-session";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.gawk
          pkgs.getent
          pkgs.iproute2
          pkgs.jq
        ];
        text = ''
          mapfile -t peers < <(
            ss -Htn state established '( sport = :ssh )' |
              awk '{ peer = $4; sub(/:[0-9]+$/, "", peer); gsub(/[][]/, "", peer); sub(/^::ffff:/, "", peer); print peer }' |
              sort -u
          )
          if [ "''${#peers[@]}" -eq 0 ]; then
            echo '{"text": "", "class": "idle"}'
            exit 0
          fi
          names=()
          for peer in "''${peers[@]}"; do
            name=$(timeout 1 getent hosts "$peer" | awk '{ print $2; exit }') || true
            names+=("''${name:-$peer}")
          done
          printf '%s\n' "''${names[@]}" |
            jq -Rsc 'split("\n") | map(select(. != "")) | {text: "󰢹", class: "active", tooltip: ("SSH session from " + join(", "))}'
        '';
      };

      stayAwake = {
        format = "{icon}";
        tooltip-format-activated = "Staying awake: the screen will not lock" + hint "Left: allow idle lock";
        tooltip-format-deactivated = "The screen locks when idle" + hint "Left: stay awake";
      };

      tailscale = show: {
        exec = "${lib.getExe tailscaleStatus} ${show}";
        return-type = "json";
        interval = 30;
        signal = bar.signal.tailscale;
        on-click = "${lib.getExe pkgs.kitty} --hold tailscale status";
        on-click-right = bar.refresh "tailscale";
      };
    in
    {
      programs.waybar = {
        settings.mainBar = {
          modules-center = lib.mkBefore [
            "idle_inhibitor#alert"
            "custom/tailscale#alert"
            "custom/remote-session"
          ];
          "group/notification" = {
            orientation = "horizontal";
            drawer = {
              transition-duration = 300;
              transition-left-to-right = false;
            };
            modules = [
              "custom/notification"
              "idle_inhibitor"
              "custom/tailscale"
            ];
          };
          idle_inhibitor = stayAwake // {
            format-icons = {
              activated = "";
              deactivated = "";
            };
          };
          "idle_inhibitor#alert" = stayAwake // {
            format-icons = {
              activated = "";
              deactivated = "";
            };
          };
          "custom/tailscale" = tailscale "connected";
          "custom/tailscale#alert" = tailscale "alert";
          "custom/remote-session" = {
            exec = lib.getExe remoteSessions;
            return-type = "json";
            interval = 5;
            signal = bar.signal.remote-session;
          };
        };
        style = lib.mkAfter ''
          #idle_inhibitor.activated:not(.alert),
          #idle_inhibitor.alert.deactivated,
          #custom-tailscale:not(.connected):not(.stopped):not(.exit-node),
          #custom-remote-session.idle {
            padding: 0;
          }
          #idle_inhibitor.activated {
            color: #${colors.base0A};
          }
          #custom-tailscale.exit-node {
            color: #${colors.base0D};
          }
          #custom-tailscale.stopped,
          #custom-remote-session {
            color: #${colors.base08};
          }
        '';
      };
    };
}
