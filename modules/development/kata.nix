{ den, inputs, ... }:
{
  den.aspects.coding-agents.includes = [ den.aspects.kata ];

  den.aspects.kata.provides.to-users.homeManager =
    { lib, pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      context = lib.mkAfter (builtins.readFile ./kata.md);
    in
    {
      home.packages = [
        inputs.kata.packages.${system}.kata
      ];

      codyos.codingAgents.skills.kata = "${inputs.kata}/skills/kata";

      programs = {
        opencode = { inherit context; };
        claude-code = { inherit context; };
        codex = { inherit context; };
        antigravity-cli.context.AGENTS = context;
        kiwari.interactiveContext = context;
      };
    };
}
