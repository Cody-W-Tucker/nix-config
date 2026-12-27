lib:
let
  inherit (lib) mkOption types;
in
types.submodule {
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
}
