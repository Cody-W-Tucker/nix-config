{
  den.aspects.harness.provides.to-users.homeManager =
    { config, ... }:
    {
      programs.antigravity-cli = {
        enable = true;
        enableMcpIntegration = true;
        mutableSettings = true;
        inherit (config.codyos.harness) skills;
      };
    };
}
