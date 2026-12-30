{ den, ... }:
{
  den.aspects.nightly-repair = {
    meta.need = {
      experience = "When overnight automation fails, an agent starts on it, and I am asked only what it cannot decide.";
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
            config.codyos.escalate.package
          ];
          excludeShellChecks = [
            "SC2089"
            "SC2090"
          ];
          runtimeEnv = {
            HEALTH_CHECK_UNFINISHED = "The health check after the NAS upgrade did not finish";
            ROLLED_BACK_MEANING = "The upgrade broke something, and the new version is held until main changes.";
            NOT_SWITCHED_MEANING = "Nothing on the NAS changed.";
            UNCHANGED_MEANING = "Nothing was switched or rolled back.";
            UNCLEAR_MEANING = "It is not clear yet whether anything switched.";
            UPGRADE_INSTRUCTIONS = "Start with: journalctl -u nixos-upgrade-health -u nixos-upgrade --since -12h\n${config.codyos.escalate.protocol}";

            OWN_UPDATE_FAILED = updateFailed "your own projects";
            UPSTREAM_UPDATE_FAILED = updateFailed "upstream packages";
            UPDATE_INSTRUCTIONS = lib.trim ''
              Start with: journalctl -u nightly-inputs@UPDATE_SCOPE --since -12h
              The next update waits until no update/flake-inputs-UPDATE_SCOPE-* branch is left.
              ${config.codyos.escalate.protocol}
            '';
          };
          text = builtins.readFile ./nightly-repair.sh;
        };
      in
      {
        codyos.escalate.handledUnits = [
          "nightly-inputs@.*"
          "nixos-upgrade(-health)?[.]service"
        ];

        systemd.services."nightly-repair@" = {
          description = "Open a repair session for failed overnight automation (%i)";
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
