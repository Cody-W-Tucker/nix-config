{ den, ... }:
{
  den.aspects = {
    nas.includes = [ den.aspects.docker ];
    docker.meta.need = "Apps that only ship as containers, such as Langfuse, Excalidraw and paperless-gpt, have an engine to run on.";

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
