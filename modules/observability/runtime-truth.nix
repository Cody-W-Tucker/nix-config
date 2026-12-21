{ den, ... }:
{
  den = {
    default.includes = [ den.aspects.runtime-truth ];
    aspects = {
      beast.includes = [ den.aspects.stale-apps ];

      runtime-truth = {
        meta.need = "Check candidate boot ordering and see unresolved job failures after a reboot.";
        nixos =
          { config, pkgs, ... }:
          let
            units = config.environment.etc."systemd/system".source;
            systemd = config.systemd.package;
            tool = pkgs.writeShellApplication {
              name = "runtime-truth";
              runtimeInputs = [
                config.nix.package
                systemd
              ];
              text = ''
                exec ${pkgs.python3}/bin/python3 ${./runtime-truth.py} "$@"
              '';
            };
          in
          {
            environment.systemPackages = [ tool ];
            system.preSwitchChecks.boot-order = ''
              SYSTEMD_UNIT_PATH=${units} ${tool}/bin/runtime-truth verify default.target
            '';
          };
      };

      stale-apps = {
        meta.need = "Tell me which running desktop apps need a restart after an update.";
        provides.to-users.homeManager =
          { pkgs, ... }:
          {
            systemd.user.services.stale-apps = {
              Unit.Description = "Report desktop apps still running an earlier generation";
              Service = {
                Type = "oneshot";
                Environment = "PATH=${pkgs.libnotify}/bin";
                ExecStart = "/run/current-system/sw/bin/runtime-truth notify";
              };
            };
            systemd.user.timers.stale-apps = {
              Unit = {
                Description = "Look for stale desktop apps during the graphical session";
                PartOf = [ "graphical-session.target" ];
              };
              Timer = {
                OnActiveSec = "1min";
                OnUnitActiveSec = "10min";
              };
              Install.WantedBy = [ "graphical-session.target" ];
            };
          };
      };
    };
  };
}
