{
  den.aspects.coding-agents.provides.to-users.homeManager =
    { config, lib, ... }:
    let
      pi = config.programs.pi-coding-agent;
    in
    {
      programs.pi-coding-agent = {
        enable = true;
        mutableSettings = true;
        models.providers.opencode-go.modelOverrides."muse-ember-1.1".compat.supportsStrictMode = true;
      };

      home.file."${pi.configDir}/mcp.json".text = builtins.toJSON {
        mcpServers = lib.mapAttrs (
          _: server: lib.filterAttrs (_: value: value != null && value != [ ] && value != { }) server
        ) config.programs.mcp.servers;
      };
    };
}
