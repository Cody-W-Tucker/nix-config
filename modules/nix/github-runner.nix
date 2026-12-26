{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.github-runner ];

  den.aspects.github-runner = {
    meta.need = "Every host is built on my NAS before a pull request can merge.";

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
