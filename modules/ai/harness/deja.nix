{ den, ... }:
{
  den.aspects = {
    beast.includes = [ den.aspects.deja.beast ];

    deja.beast.provides.to-users.homeManager = {
      xdg.configFile."deja/exclude".text = ''
        harness:pi
      '';
    };

    harness.homeManager =
      {
        host,
        inputs,
        lib,
        osConfig,
        pkgs,
        ...
      }:
      let
        deja = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.deja-vu;
        embedding = import ./_deja-embedding.nix (
          if host.localAi then "127.0.0.1" else osConfig.codyos.site.hosts.nas.tailscale
        );
        dejaMcp = pkgs.writeShellApplication {
          name = "deja-mcp";
          runtimeInputs = [ pkgs.sqlite ];
          text = ''
            ${lib.concatStringsSep "\n" (
              lib.mapAttrsToList (name: value: "export ${name}=${lib.escapeShellArg value}") embedding
            )}
            exec ${lib.getExe deja} mcp
          '';
        };
      in
      {
        home = {
          sessionVariables = embedding;
          packages = [
            deja
            pkgs.sqlite
          ];
        };

        codyos.harness.skills.deja-search = "${deja.src}/skills/deja-search";

        programs.mcp.servers.deja.command = lib.getExe dejaMcp;

        programs.opencode.settings.plugins = [
          {
            package = "${deja.src}/extensions/opencode";
            options = {
              autoRecall = false;
              tools = false;
            };
          }
        ];
      };
  };
}
