{ den, ... }:
{
  den.aspects = {
    home.includes = [ den.aspects.actual-budget ];

    actual-budget = {
      meta.need = "We share one household budget that I run.";

      nixos =
        {
          config,
          mkNginxVhost,
          ...
        }:

        let
          inherit (config.codyos.site) domain;
          inherit (config.services.actual.settings) userFiles;
        in
        {
          codyos.homepage.cards.ActualBudget = {
            group = "Home";
            order = 50;
            card = {
              href = "https://budget.${domain}";
              icon = "https://budget.${domain}/favicon.ico";
              description = "Personal Budget";
            };
          };

          services = {
            actual = {
              enable = true;
              settings.port = 5006;
              settings.hostname = "127.0.0.1";
            };

            nginx.virtualHosts = mkNginxVhost {
              host = "budget.${domain}";
              port = config.services.actual.settings.port;
              proxyWebsockets = true;
            };

            restic.backups.nas-files = {
              paths = [ userFiles ];
              exclude = [ "${userFiles}/group-*.sqlite*" ];
            };
          };

          nas.backups.sqlite = [
            {
              name = "actual";
              source = "/var/lib/actual/server-files/account.sqlite";
            }
          ];

          nas.backups.sqliteMatching = [
            {
              name = "actual";
              directory = userFiles;
              pattern = "group-*.sqlite";
            }
          ];

        };
    };

    hermes-cody.nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        actual = config.services.actual;
      in
      {
        sops = {
          secrets = lib.genAttrs [
            "actual-budget-mcp-password"
            "actual-budget-mcp-sync-id"
          ] (_: { });
          templates."hermes-budget-env" = {
            content = ''
              ACTUAL_PASSWORD=${config.sops.placeholder."actual-budget-mcp-password"}
              ACTUAL_SYNC_ID=${config.sops.placeholder."actual-budget-mcp-sync-id"}
            '';
            restartUnits = [ "hermes-agent.service" ];
          };
        };

        codyos.hermes-agent.services.budget = {
          use = "Cody's budget, accounts and spending in Actual.";
          via = "the `actual` command (see the `budget` skill)";
        };

        services.hermes-agent = {
          extraPackages = [
            (pkgs.writeShellApplication {
              name = "actual";
              runtimeInputs = [ pkgs.nodejs_22 ];
              runtimeEnv.NPM_CONFIG_UPDATE_NOTIFIER = "false";
              text = ''exec npx --yes --prefer-offline @actual-app/cli@${actual.package.version} "$@"'';
            })
          ];
          environment.ACTUAL_SERVER_URL = "http://${actual.settings.hostname}:${toString actual.settings.port}";
          environmentFiles = [ config.sops.templates."hermes-budget-env".path ];
        };

        environment.etc."hermes/skills/budget".source = pkgs.linkFarm "hermes-budget-skills" {
          "finance/budget" = pkgs.writeTextDir "SKILL.md" ''
            ---
            name: budget
            description: Read and update Cody's Actual budget, accounts, transactions, categories, payees, rules and schedules with the `actual` CLI.
            ---
            The `actual` command is already connected to Cody's Actual server and budget;
            do not pass a server URL, password or sync ID. Run `actual --help` or
            `actual <command> --help` for the full command list.

            - Amounts are integer cents: `-2500` is -$25.00. JSON output (the default)
              stays in cents; `--format table` shows dollars for Cody.
            - Look up IDs by name: `actual server get-id --type accounts --name "Checking"`.
            - Recent spending: `actual query run --last 10 --format table`.
            - When summing or counting transactions, filter `"is_parent": false` so split
              transactions are not counted twice; `category.name` is null when uncategorized.
            - Fetch a whole date range in one query and aggregate it yourself. Each call
              opens a new server connection, and a tight loop of calls can get rate limited.
            - Commands that create, update, delete, close or merge change Cody's real
              budget. Say what you will change and get Cody's go-ahead first.
          '';
        };
      };
  };
}
