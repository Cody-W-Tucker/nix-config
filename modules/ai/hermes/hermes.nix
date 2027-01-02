{ den, inputs, ... }:
{
  den.aspects.personal-assistants.server = {
    meta.need = {
      name = "agents";
      experience = "An always-on personal agent has my context, learns how I like to work and helps me manage my life.";
      partOf = null;
    };
    includes = [ den.aspects.hermes ];
  };

  den.aspects.hermes.nixos =
    {
      config,
      lib,
      mkNginxVhost,
      pkgs,
      ...
    }:
    let
      hermes = import ./_package.nix { inherit inputs pkgs; };
    in
    {
      options.codyos.hermes-agent.extraPythonPackages = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [ ];
        description = "Python packages added to the Hermes venv through services.hermes-agent.package, so both assistants share one package evaluation.";
      };

      config = {
        _module.args.mkHermesGateway = import ./_gateway.nix {
          inherit
            config
            inputs
            lib
            mkNginxVhost
            pkgs
            ;
        };

        kintsugi.workarounds.hermes-patchelf = hermes.patchelfWorkaround // {
          breaks = "Building the Hermes agent package fails because the patchelf patch Hermes backports does not apply.";
        };

        services.hermes-agent.package = hermes.package.override {
          version = (lib.importTOML "${inputs.hermes-agent}/pyproject.toml").project.version;
          inherit (config.codyos.hermes-agent) extraPythonPackages;
        };
      };
    };
}
