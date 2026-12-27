{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.excalidraw ];

  den.aspects.excalidraw = {
    meta.need = "I sketch on a browser whiteboard.";

    includes = [ den.aspects.docker ];

    nixos =
      {
        config,
        mkNginxVhost,
        ...
      }:

      let
        inherit (config.codyos.site) domain;
      in
      {
        codyos.homepage.cards.ExcaliDraw = {
          group = "Tools";
          order = 40;
          card = {
            href = "https://draw.${domain}";
            icon = "excalidraw";
            description = "Whiteboard";
          };
        };

        virtualisation.oci-containers.containers.excalidraw = {
          image = "excalidraw/excalidraw:latest@sha256:f7ee194addd607bf831d2af0f0a34463dd4225e426cf35199ef0b12a803398e9";
          environment = {
            TZ = config.time.timeZone;
          };
          ports = [
            "127.0.0.1:2919:80"
          ];
        };

        services.nginx.virtualHosts = mkNginxVhost {
          host = "draw.${domain}";
          port = 2919;
          sso = true;
          locationExtraConfig = ''
            client_max_body_size 10M;
          '';
        };
      };
  };
}
