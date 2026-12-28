{ den, ... }:
{
  den.aspects = {
    docker.meta.need = "Apps that only ship as containers have an engine to run on.";

    docker.nixos.virtualisation = {
      docker = {
        enable = true;

        autoPrune.enable = true;
      };

      oci-containers.backend = "docker";
    };
  };
}
