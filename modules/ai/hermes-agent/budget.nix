{
  den.aspects.hermes-agent.nixos =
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
      codyos.hermes-agent.services.budget = {
        use = "Cody's budget, accounts and spending in Actual.";
        via = "the `actual` command (see the `budget` skill)";
      };

      warnings = lib.optional (pkgs.actual-cli.version != actual.package.version) ''
        actual-cli ${pkgs.actual-cli.version} differs from the Actual server ${actual.package.version}.
        Regenerate packages/actual-cli/package-lock.json for the server's version so Hermes
        does not open the budget with a mismatched client.
      '';

      services.hermes-agent = {
        extraPackages = [ pkgs.actual-cli ];
        environment.ACTUAL_SERVER_URL = "http://${actual.settings.hostname}:${toString actual.settings.port}";
      };

      sops = {
        secrets = lib.genAttrs [
          "actual-budget-mcp-password"
          "actual-budget-mcp-sync-id"
        ] (_: { });
        templates."hermes-env".content = ''
          ACTUAL_PASSWORD=${config.sops.placeholder."actual-budget-mcp-password"}
          ACTUAL_SYNC_ID=${config.sops.placeholder."actual-budget-mcp-sync-id"}
        '';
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
}
