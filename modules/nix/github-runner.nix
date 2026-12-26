{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.github-runner ];

  den.aspects.github-runner = {
    meta.need = "Pull requests into main from my own branches build every host on my NAS, and code from forks never runs there.";

    nixos =
      { config, pkgs, ... }:
      {
        sops.secrets."github-runner-pat" = { };

        services.github-runners.nas = {
          enable = true;
          name = "nas";
          url = "https://github.com/Cody-W-Tucker/nix-config";
          tokenFile = config.sops.secrets."github-runner-pat".path;
          tokenType = "access";
          ephemeral = true;
          replace = true;
          extraLabels = [
            "nixos"
            "nas"
          ];
          extraPackages = [
            pkgs.git
            pkgs.nix
          ];
        };
      };
  };
}
