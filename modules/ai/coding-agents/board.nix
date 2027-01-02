{
  den.aspects.coding-agents.provides.to-users.homeManager =
    {
      config,
      osConfig,
      pkgs,
      ...
    }:
    {
      sops.secrets."msgboard-agent-token" = { };

      home.packages = [
        (pkgs.writeShellApplication {
          name = "board";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.curl
            pkgs.jq
          ];
          runtimeEnv = {
            BOARD_URL = "https://board.${osConfig.codyos.site.domain}";
            BOARD_TOKEN_FILE = config.sops.secrets."msgboard-agent-token".path;
          };
          text = builtins.readFile ./board/board.sh;
        })
      ];
      codyos.codingAgents.skills.board = ./board/SKILL.md;
    };
}
