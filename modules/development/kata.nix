{ den, inputs, ... }:
{
  den.aspects.harness.includes = [ den.aspects.kata ];

  den.aspects.kata.provides.to-users.homeManager =
    { lib, pkgs, ... }:
    let
      context = lib.mkAfter (builtins.readFile ./kata.md);
    in
    {
      home.packages = [ inputs.kata.packages.${pkgs.stdenv.hostPlatform.system}.kata ];

      codyos.harness.skills.kata = "${inputs.kata}/skills/kata";

      programs = {
        opencode = { inherit context; };
        claude-code = { inherit context; };
        codex = { inherit context; };
        antigravity-cli.context.AGENTS = context;
        playbook.interactiveContext = context;
      };
    };
}
