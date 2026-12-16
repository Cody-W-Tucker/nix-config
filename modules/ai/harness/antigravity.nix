{
  den.aspects.harness.homeManager =
    {
      config,
      inputs,
      pkgs,
      ...
    }:
    {
      programs.antigravity-cli = {
        enable = true;
        package = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli;
        enableMcpIntegration = true;
        mutableSettings = true;
        skills = config.codyos.harness.skills // {
          experiment = "${inputs.cognitive-assistant}/harness/skills/experiment/SKILL.md";
        };
      };
    };
}
