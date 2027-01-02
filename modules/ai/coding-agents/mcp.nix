{
  den.aspects.coding-agents.provides.to-users.homeManager =
    {
      inputs,
      lib,
      pkgs,
      ...
    }:
    {
      programs.mcp = {
        enable = true;
        servers = {
          exa.url = "https://mcp.exa.ai/mcp";
          context7.command = lib.getExe pkgs.context7-mcp;
          gh_grep.url = "https://mcp.grep.app";
          nixos-option-search.command =
            lib.getExe
              inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.mcp-nixos;
        };
      };
    };
}
