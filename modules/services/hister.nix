{ den, ... }:
{
  den.aspects = {
    read = {
      meta.need = "What I read and save feeds my agents, my client services, my own learning and CodyOS.";
      includes = [ den.aspects.hister ];
    };
    harness.includes = [ den.aspects.hister.client ];

    hister = {
      meta.need = {
        experience = "I tell a coding agent I was looking at something earlier and it finds the page without a link, and I can search for it too.";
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

      client.provides.to-users.homeManager =
        {
          config,
          inputs,
          lib,
          osConfig,
          pkgs,
          ...
        }:
        let
          histerMcp = pkgs.writeShellApplication {
            name = "hister-mcp";
            text = ''
              HISTER_AUTH="Bearer $(< ${config.sops.secrets.hister-access-token.path})"
              export HISTER_AUTH
              exec ${
                lib.getExe inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.mcp-remote
              } "https://hister.${osConfig.codyos.site.domain}/mcp" \
                --header "Authorization:\''${HISTER_AUTH}" "$@"
            '';
          };
        in
        {
          sops.secrets.hister-access-token = { };
          programs.mcp.servers.hister.command = lib.getExe histerMcp;
        };
    };
  };
}
