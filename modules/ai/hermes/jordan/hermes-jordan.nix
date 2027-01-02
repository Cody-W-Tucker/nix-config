{ den, ... }:
{
  den.aspects.personal-assistants.server.includes = [ den.aspects.hermes-jordan ];

  den.aspects.hermes-jordan = {
    meta.need = {
      experience = "Jordan has her own Hermes on her phone for our home, recipes, budget and documents and for her own work, with her own chats and accounts.";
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
        codys = config.services.hermes-agent;
        fromCodys = names: lib.filter (package: lib.elem (lib.getName package) names);
        skills = pkgs.linkFarm "hermes-jordan-skills" {
          "household/household" = pkgs.writeTextDir "SKILL.md" ''
            ---
            name: household
            description: The household services you reach for Jordan and how to use each.
            ---
            You run on the family NAS as the `hermes-jordan` system user and work for Jordan.

            - Home: lights, climate, sensors and automations through the `ha_*` tools.
            - Recipes and meal plans: Mealie's API at `$MEALIE_BASE_URL` with `$MEALIE_API_KEY`.
            - Documents: the `paperless` MCP server.
            - Budget: the shared household budget in Actual through the `actual` command,
              already connected; run `actual --help`. Amounts are integer cents. Filter
              `"is_parent": false` when summing so splits are not counted twice. Commands
              that create, update, delete, close or merge change the real budget: say what
              you will change and get Jordan's go-ahead first.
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
            restartUnits = [ "hermes-jordan.service" ];
          };
        };

        services.hermes-jordan = {
          extraPackages = fromCodys [ "actual" ] codys.extraPackages;
          extraPlugins = fromCodys [ "homeassistant" ] codys.extraPlugins;
          mcpServers.paperless = codys.mcpServers.paperless;
          environment = {
            inherit (codys.environment)
              ACTUAL_SERVER_URL
              FIRECRAWL_API_URL
              HASS_URL
              MEALIE_BASE_URL
              ;
          };
          environmentFiles = [ config.sops.templates."hermes-jordan-env".path ];
          settings = {
            bot_peers.cody.url = "http://127.0.0.1:${codys.environment.API_SERVER_PORT}";
            skills.external_dirs = [ "${skills}" ];
          };
        };
      };
  };
}
