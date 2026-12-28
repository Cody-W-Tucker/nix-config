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
      repo = "/etc/nixos";
      fetchMain = "timeout 10 git -C ${repo} fetch --quiet origin main";

      updateStatus = pkgs.writeShellApplication {
        name = "waybar-update";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.findutils
          pkgs.git
          pkgs.jq
        ];
        text = ''
          repo=${repo}
          hint=${lib.escapeShellArg "\n\n<small>Left: run update · Right: check now</small>"}
          hidden() {
            echo '{"text": "", "class": "current"}'
            exit 0
          }
          badge() {
            jq -nc --arg body "$1" --arg hint "$hint" '{text: "󰚰", class: "available", tooltip: (($body | @html) + $hint)}'
            exit 0
          }

          fetch_head="$(git -C "$repo" rev-parse --absolute-git-dir)/FETCH_HEAD"
          if [ -z "$(find "$fetch_head" -mmin -15 2>/dev/null)" ]; then
            ${fetchMain} 2>/dev/null || true
          fi

          target=$(git -C "$repo" rev-parse --verify --quiet origin/main) || hidden
          running=$(nixos-version --configuration-revision 2>/dev/null) || running=""
          running=''${running%-dirty}

          if [ -z "$running" ]; then
            badge "This system does not record which commit it runs."
          fi
          if git -C "$repo" merge-base --is-ancestor "$target" "$running" 2>/dev/null; then
            hidden
          fi
          if behind=$(git -C "$repo" rev-list --count "$running..$target" 2>/dev/null); then
            log=$(git -C "$repo" log --format='• %s' -n 5 "$running..$target")
            badge "$behind commits on main are not running yet:
          $log"
          fi
          badge "This system runs $running, which is not on main."
        '';
      };
    in
    {
      programs.waybar.settings.mainBar = {
        "group/center".modules = lib.mkAfter [ "custom/update" ];
        "custom/update" = {
          exec = lib.getExe updateStatus;
          return-type = "json";
          interval = 600;
          signal = bar.signal.update;
          on-click = "${lib.getExe pkgs.kitty} --class codyos-update --hold update; ${bar.refresh "update"}";
          on-click-right = "${fetchMain}; ${bar.refresh "update"}";
        };
      };

      programs.waybar.style = lib.mkAfter ''
        #custom-update {
          color: #${config.lib.stylix.colors.base0D};
        }
      '';

      wayland.windowManager.hyprland.settings.window_rule = [
        {
          match.class = "^(codyos-update)$";
          float = true;
        }
      ];
    };
}
