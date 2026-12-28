{ den, ... }:
{
  den.aspects = {
    read = {
      meta.need = "What I read and save feeds my agents, my client services, my own learning and CodyOS.";
      includes = [ den.aspects.hister ];
    };

    hister = {
      meta.need = {
        experience = "I tell Hermes I was looking at something earlier and it finds the page without a link, and I can search for it too.";
        partOf = "read";
      };

      nixos =
        {
          config,
          mkNginxVhost,
          ...
        }:
        let
          inherit (config.codyos.site) domain;
          llamaSwap = import ../ai/models/_endpoint.nix;
          host = "hister.${domain}";
          port = 4433;
        in
        {
          codyos.homepage.cards.Hister = {
            group = "Read";
            order = 61;
            card = {
              href = "https://${host}";
              icon = "mdi-history";
              description = "Browsing History Search";
            };
          };

          sops.secrets."hister-access-token" = { };
          sops.templates."hister-env" = {
            content = ''
              HISTER__APP__ACCESS_TOKEN=${config.sops.placeholder."hister-access-token"}
            '';
            restartUnits = [ "hister.service" ];
          };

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

    hermes-cody.nixos =
      { config, ... }:
      let
        inherit (config.services.hister.settings) server;
      in
      {
        services.hermes-agent.mcpServers.hister = {
          url = "http://${server.address}/mcp";
          headers.Authorization = "Bearer \${HISTER_ACCESS_TOKEN}";
        };

        codyos.hermes-agent = {
          extraEnvLines = [ "HISTER_ACCESS_TOKEN=${config.sops.placeholder."hister-access-token"}" ];
          services.hister = {
            use = "Pages Cody has visited, for when he mentions something he was looking at in his browser.";
            via = "the `hister` MCP server";
          };
        };
      };
  };
}
