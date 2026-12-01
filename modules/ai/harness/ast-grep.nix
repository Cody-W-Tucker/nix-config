{
  den.aspects.harness.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      server = {
        command = lib.getExe pkgs.ast-grep;
        args = [ "lsp" ];
      };
    in
    {
      home = {
        packages = [ pkgs.ast-grep ];

        file = {
          ".grok/lsp.json".text = builtins.toJSON {
            ast-grep = server // {
              extensionToLanguage.".nix" = "nix";
            };
          };

          "${config.programs.pi-coding-agent.configDir}/lsp.json".text = builtins.toJSON {
            version = 1;
            servers = [
              {
                id = "ast-grep";
                enabled = true;
                include = [ "**/*.nix" ];
                rootMarkers = [ "sgconfig.yml" ];
                bin = server.command;
                inherit (server) args;
                cwd = "{root}";
                languageIdByExtension.".nix" = "nix";
              }
            ];
          };
        };
      };

      programs = {
        opencode.settings.lsp.ast-grep = {
          command = [ server.command ] ++ server.args;
          extensions = [ ".nix" ];
        };

        pi-coding-agent.settings.packages = [ "npm:pi-lsp@0.1.8" ];

        claude-code.plugins.ast-grep = pkgs.linkFarm "ast-grep-claude-plugin" {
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
    };
}
