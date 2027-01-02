{
  den.aspects.coding-agents.provides.to-users.homeManager =
    { config, ... }:
    {
      programs.antigravity-cli = {
        enable = true;
        enableMcpIntegration = true;
        mutableSettings = true;
        inherit (config.codyos.codingAgents) skills;
      };
    };
}
