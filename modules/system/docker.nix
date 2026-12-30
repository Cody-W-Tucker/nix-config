{ den, ... }:
{
  den.aspects = {
    docker.meta.need = {
      experience = "Apps that only ship as containers have an engine to run on.";
      partOf = null;
    };

    docker.nixos.virtualisation = {
      docker = {
        enable = true;

        autoPrune.enable = true;
      };

      oci-containers.backend = "docker";
    };
  };
}
