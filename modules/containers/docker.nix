{ den, ... }:
{
  den.aspects = {
    nas.includes = [ den.aspects.docker ];

    docker.nixos.virtualisation = {
      docker = {
        enable = true;
        autoPrune = {
          enable = true;
          dates = "weekly";
        };
      };
      oci-containers.backend = "docker";
    };
  };
}
