{ den, ... }:
{
  den.default.includes = [ den.aspects.outcomes ];

  den.aspects.outcomes.nixos =
    { config, lib, ... }:
    let
      inherit (lib) mkOption types;
      problemType = types.submodule {
        options = {
          when = mkOption {
            type = types.str;
            description = "PromQL expression that returns a series, with its `host` label, while the problem exists.";
          };
          for = mkOption {
            type = types.str;
            default = "0s";
            description = "How long the problem must last before it counts.";
          };
          message = mkOption {
            type = types.str;
            description = "What Cody and the agent are told, as a Prometheus template. The first sentence is the headline; UNIT_DESCRIPTION becomes the failed unit's description.";
          };
          task = mkOption {
            type = types.str;
            default = "";
            description = "Extra instructions for the agent, ahead of the shared protocol.";
          };
        };
      };
      alerted = lib.filterAttrs (_: outcome: outcome.alert != null) config.codyos.outcomes;
    in
    {
      options.codyos.outcomes = mkOption {
        default = { };
        description = "Outcome contracts guarding declared needs, optionally compiling alerts into codyos.escalate.problems.";
        type = types.attrsOf (
          types.submodule {
            options = {
              need = mkOption {
                type = types.str;
                description = "Name of the playbook.needs or aspect need this outcome guards.";
              };
              eval = mkOption {
                type = types.str;
                description = "Metric or probe measuring whether the promise holds.";
              };
              target = mkOption {
                default = null;
                description = "Optional improvement target for this outcome.";
                type = types.nullOr (
                  types.submodule {
                    options = {
                      toward = mkOption {
                        type = types.str;
                        description = "What better looks like.";
                      };
                      reviewBy = mkOption {
                        type = types.nullOr types.str;
                        default = null;
                        description = "Optional YYYY-MM-DD review date.";
                      };
                    };
                  }
                );
              };
              alert = mkOption {
                default = null;
                description = "Optional alert compiled into codyos.escalate.problems.<name>.";
                type = types.nullOr problemType;
              };
            };
          }
        );
      };

      config = {
        assertions = lib.mapAttrsToList (name: outcome: {
          assertion = builtins.hasAttr outcome.need config.playbook.needs;
          message = "codyos.outcomes.${name}.need '${outcome.need}' does not match any declared need in playbook.needs.";
        }) config.codyos.outcomes;

        codyos.escalate.problems = lib.mapAttrs (_: outcome: outcome.alert) alerted;
      };
    };
}
