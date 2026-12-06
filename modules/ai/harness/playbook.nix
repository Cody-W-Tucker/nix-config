{ inputs, ... }:
{
  den.aspects.harness.homeManager =
    { pkgs, ... }:
    {
      imports = [ inputs.dev-templates.homeManagerModules.default ];

      programs.playbook = {
        enable = true;
        grok = true;
      };

      home.packages = [
        pkgs.ast-grep
        pkgs.codyos-check
      ];
    };
}
