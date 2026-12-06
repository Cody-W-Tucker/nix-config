{ den, ... }:
{
  den.aspects = {
    nas.includes = [ den.aspects.open-webui ];
    open-webui.meta.need = "I talk to local models in Open WebUI.";
  };

  den.aspects.open-webui.nixos =
    {
      config,
      mkNginxVhost,
      pkgs,
      ...
    }:

    let
      inherit (config.codyos.site) domain;
    in
    {
      codyos.homepage.cards = {
        Open-WebUI = {
          group = "Business";
          order = 10;
          card = {
            href = "https://chat.${domain}";
            icon = "open-webui";
            description = "AI Chat Interface";
          };
        };
        Qdrant = {
          group = "Tools";
          order = 30;
          card = {
            href = "https://qdrant.${domain}/dashboard";
            icon = "https://qdrant.${domain}/dashboard/favicon.ico";
            description = "Vector DB";
          };
        };
      };

      sops.secrets."qdrant-env" = { };
      systemd.services.qdrant.serviceConfig.EnvironmentFile = config.sops.secrets."qdrant-env".path;

      services = {
        open-webui = {
          enable = true;
          package = pkgs.open-webui.overridePythonAttrs (oldAttrs: {
            dependencies = oldAttrs.dependencies ++ [ pkgs.python3Packages.qdrant-client ];
          });
          host = "127.0.0.1";
          port = 8080;
          environmentFile = config.sops.secrets."qdrant-env".path;
          environment = {
            HOME = "/var/lib/open-webui";
            SCARF_NO_ANALYTICS = "True";
            DO_NOT_TRACK = "True";
            ANONYMIZED_TELEMETRY = "False";

            WEBUI_URL = "https://chat.${domain}";
            WEBUI_SECRET_KEY = "local-only";
            USE_CUDA_DOCKER = "true";
            VECTOR_DB = "qdrant";
            QDRANT_URI = "http://127.0.0.1:6333";
            ENABLE_QDRANT_MULTITENANCY_MODE = "True";
            QDRANT_ON_DISK = "True";
            CONTENT_EXTRACTION_ENGINE = "tika";
            TIKA_SERVER_URL = "http://127.0.0.1:${toString config.services.tika.port}";
            ENABLE_RAG_HYBRID_SEARCH = "True";

            ENABLE_FORWARD_USER_INFO_HEADERS = "True";
          };
        };
        qdrant = {
          enable = true;
          settings = {
            storage.hnsw_index.on_disk = true;
            service.host = "127.0.0.1";
          };
        };
        nginx.virtualHosts =
          (mkNginxVhost {
            host = "qdrant.${domain}";
            locations = {
              "/".proxyPass = "http://127.0.0.1:6333";
              "/grpc" = {
                proxyPass = "http://127.0.0.1:6334";
                extraConfig = ''
                  grpc_set_header Host $host;
                  grpc_set_header X-Real-IP $remote_addr;
                  grpc_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                  grpc_pass grpc://127.0.0.1:6334;
                '';
              };
            };
          })
          // (mkNginxVhost {
            host = "chat.${domain}";
            inherit (config.services.open-webui) port;
            proxyWebsockets = true;
            locationExtraConfig = ''
              proxy_buffering off;
              client_max_body_size 256m;
            '';
          });
      };
    };
}
