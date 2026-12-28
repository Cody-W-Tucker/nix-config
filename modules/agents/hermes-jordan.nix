{
  den,
  inputs,
  ...
}:
{
  den.aspects.agents.includes = [ den.aspects.hermes-jordan ];

  den.aspects.hermes-jordan = {
    meta.need = {
      experience = "Jordan has her own Hermes on her phone, with our home, recipes, budget and documents, and her own chats and accounts.";
      partOf = "agents";
      servedBy = [
        "systemd.services.hermes-jordan"
        "users.users.hermes-jordan"
      ];
    };

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        mine = config.services.hermes-agent;
        user = "hermes-jordan";
        endpoint = import ./_hermes-cody-endpoint.nix;
        llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
        fromMine = names: lib.filter (p: lib.elem (lib.getName p) names);
        skills = pkgs.linkFarm "hermes-jordan-skills" {
          "household/household" = pkgs.writeTextDir "SKILL.md" ''
            ---
            name: household
            description: The household services you reach for Jordan and how to use each.
            ---
            You run on the family NAS as the `${user}` system user and work for Jordan.

            - Home: lights, climate, sensors and automations through the `ha_*` tools.
            - Recipes and meal plans: Mealie's API at `$MEALIE_BASE_URL` with `$MEALIE_API_KEY`.
            - Documents: the `paperless` MCP server.
            - Budget: the shared household budget in Actual through the `actual` command,
              already connected; run `actual --help`. Amounts are integer cents. Filter
              `"is_parent": false` when summing so splits are not counted twice. Commands
              that create, update, delete, close or merge change the real budget: say what
              you will change and get Jordan's go-ahead first.

            Policy blocks SSH, router management, other people's files and other people's
            search. A refused connection or "Permission denied" there is policy, not an outage.
          '';
        };
      in
      {
        sops = {
          secrets."hermes-jordan" = { };
          secrets."hermes-peer-cody-key" = { };
          templates."hermes-jordan-env" = {
            content = ''
              ${config.sops.placeholder."hermes-jordan"}
              HERMES_PEER_CODY_KEY=${config.sops.placeholder."hermes-peer-cody-key"}
              ACTUAL_PASSWORD=${config.sops.placeholder."actual-budget-mcp-password"}
              ACTUAL_SYNC_ID=${config.sops.placeholder."actual-budget-mcp-sync-id"}
              FIRECRAWL_API_KEY=${config.sops.placeholder.firecrawl-api-key}
              HERMES_DASHBOARD_BASIC_AUTH_USERNAME=jordan
            '';
            restartUnits = [ "${user}.service" ];
          };
        };

        codyos.hermes.instances.${user} = {
          description = "Hermes Agent Gateway for Jordan";
          subdomain = user;
          webappPort = 9120;
          hindsightBank = "jordan";
          extraPackages = [
            pkgs.curl
            pkgs.jq
            pkgs.chromium
            llmAgents.agent-browser
          ]
          ++ fromMine [ "actual" ] mine.extraPackages;
          extraPlugins = fromMine [ "homeassistant" ] mine.extraPlugins;
          mcpServers.paperless = mine.mcpServers.paperless;
          environment = {
            API_SERVER_ENABLED = "true";
            API_SERVER_HOST = "127.0.0.1";
            API_SERVER_PORT = toString endpoint.jordanApiPort;
            HASS_URL = "http://127.0.0.1:8123";
            MEALIE_BASE_URL = "http://127.0.0.1:${toString config.services.mealie.port}";
            inherit (mine.environment) ACTUAL_SERVER_URL FIRECRAWL_API_URL;
            AGENT_BROWSER_EXECUTABLE_PATH = "${pkgs.chromium}/bin/chromium";
          };
          environmentFiles = [ config.sops.templates."hermes-jordan-env".path ];
          settings = {
            bot_peers.cody.url = "http://127.0.0.1:${toString endpoint.port}";
            model = {
              default = "muse-ember-1.1";
              provider = "opencode-go";
            };
            plugins.enabled = [ "homeassistant" ];
            skills.external_dirs = [ "${skills}" ];
            browser.executable_path = lib.getExe pkgs.chromium;
            web = {
              search_backend = "firecrawl";
              extract_backend = "firecrawl";
              crawl_backend = "firecrawl";
            };
          };
        };
      };
  };
}
