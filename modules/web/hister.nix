{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.hister ];

  den.aspects.hister = {
    meta.need = {
      experience = "Agents search every page I have visited, and so can I.";
      partOf = "context";
    };

    nixos =
      {
        config,
        mkNginxVhost,
        ...
      }:
      let
        inherit (config.codyos.site) domain;
        llamaSwap = import ../ai/llama-swap/_endpoint.nix;
        host = "hister.${domain}";
        port = 4433;
      in
      {
        codyos.homepage.cards.Hister = {
          group = "Tools";
          order = 61;
          card = {
            href = "https://${host}";
            icon = "mdi-history";
            description = "Browsing History Search";
          };
        };

        sops.secrets."hister-access-token" = { };
        sops.templates."hister-env".content = ''
          HISTER__APP__ACCESS_TOKEN=${config.sops.placeholder."hister-access-token"}
        '';

        services.hister = {
          enable = true;
          environmentFile = config.sops.templates."hister-env".path;
          settings = {
            server = {
              address = "127.0.0.1:${toString port}";
              base_url = "https://${host}";
            };
            semantic_search = {
              enable = true;
              embedding_endpoint = "http://127.0.0.1:${toString llamaSwap.port}/v1/embeddings";
              embedding_model = "qwen3-embedding-0.6b";
              dimensions = 1024;
              query_prefix = "Instruct: Given a web search query, retrieve relevant passages that answer the query\nQuery: ";
              document_prefix = "";
            };
          };
        };

        services.nginx.virtualHosts = mkNginxVhost {
          inherit host port;
          proxyWebsockets = true;
        };

        nas.backups.sqlite = [
          {
            name = "hister";
            source = "/var/lib/hister/db.sqlite3";
            filename = "db.sqlite3";
          }
        ];
      };
  };
}
