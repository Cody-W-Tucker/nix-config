{
  den.aspects.harness.homeManager =
    { lib, pkgs, ... }:
    let
      server = {
        command = lib.getExe pkgs.ast-grep;
        args = [ "lsp" ];
      };
    in
    {
      home.packages = [ pkgs.ast-grep ];

      programs.opencode.settings.lsp.ast-grep = {
        command = [ server.command ] ++ server.args;
        extensions = [ ".nix" ];
      };

      home.file.".grok/lsp.json".text = builtins.toJSON {
        ast-grep = server // {
          extensionToLanguage.".nix" = "nix";
        };
      };

      programs.claude-code.plugins.ast-grep = pkgs.linkFarm "ast-grep-claude-plugin" {
        ".claude-plugin/plugin.json" = pkgs.writers.writeJSON "plugin.json" {
          name = "ast-grep";
          version = "1.0.0";
          description = "Reports the repository's lint/ rules as diagnostics through the ast-grep language server.";
          author.name = "codyos";
        };
        ".lsp.json" = pkgs.writers.writeJSON "lsp.json" {
          ast-grep = server // {
            extensionToLanguage.".nix" = "nix";
          };
        };
      };
    };
}
