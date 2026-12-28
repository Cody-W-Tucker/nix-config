{
  den.aspects.harness.homeManager =
    { config, ... }:
    {
      programs.antigravity-cli = {
        enable = true;
        enableMcpIntegration = true;
        mutableSettings = true;
        skills = config.codyos.harness.skills;
      };
    };
}
