{ inputs, ... }:
{
  den.aspects.harness.homeManager =
    { pkgs, ... }:
    {
      imports = [ inputs.playbook.homeManagerModules.default ];

      programs.playbook = {
        enable = true;
        grok = true;
        shell = true;
      };

      home.packages = [ pkgs.ast-grep ];
    };
}
