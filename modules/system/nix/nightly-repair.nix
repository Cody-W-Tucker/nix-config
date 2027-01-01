{ den, ... }:
{
  den.aspects.nightly-repair = {
    meta.need = {
      experience = "When an overnight flake input update fails, an agent starts on it, and I am asked only what it cannot decide.";
      partOf = "nightly-build";
    };
    includes = [ den.aspects.escalate ];

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        inherit (config.codyos.site) user;
        updateFailed =
          inputs:
          "The overnight flake update failed. Updates to ${inputs} were not merged, so both hosts stay on the versions they had.";
        nightlyRepair = pkgs.writeShellApplication {
          name = "nightly-repair";
          runtimeInputs = [
            pkgs.coreutils
            config.services.kintsugi.package
          ];
          excludeShellChecks = [
            "SC2089"
            "SC2090"
          ];
          runtimeEnv = {
            OWN_UPDATE_FAILED = updateFailed "your own projects";
            UPSTREAM_UPDATE_FAILED = updateFailed "upstream packages";
            UPDATE_INSTRUCTIONS = lib.trim ''
              Start with: journalctl -u nightly-inputs@UPDATE_SCOPE --since -12h
              The next update waits until no update/flake-inputs-UPDATE_SCOPE-* branch is left.
            '';
          };
          text = builtins.readFile ./nightly-repair.sh;
        };
      in
      {
        codyos.escalate.handledUnits = [ "nightly-inputs@.*" ];

        systemd.services."nightly-repair@" = {
          description = "Open a repair session for a failed flake input update (%i)";
          restartIfChanged = false;
          unitConfig.X-StopOnRemoval = false;
          path = [
            "/etc/profiles/per-user/${user.name}"
            "/run/current-system/sw"
          ];
          serviceConfig = {
            Type = "oneshot";
            User = user.name;
            ExecStart = "${nightlyRepair}/bin/nightly-repair %i";
            TimeoutStartSec = "15min";
          };
        };
      };
  };
}
