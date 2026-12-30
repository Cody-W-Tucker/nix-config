{ inputs, ... }:
{
  den.aspects.nixvim.provides.to-users.homeManager =
    { pkgs, ... }:
    {
      programs.nixvim.lsp.servers.nib = {
        enable = true;
        package = inputs.nib.packages.${pkgs.stdenv.hostPlatform.system}.default;
        config = {
          cmd = [
            "nib"
            "lsp"
          ];
          filetypes = [ "nix" ];
          root_markers = [
            ".nib.toml"
            "flake.nix"
            ".git"
          ];
          settings.nib.configurationPreference = "filesystemFirst";
          settings.nib.configuration.lint.select = [
            "repeated-keys"
            "eta-reduction"
            "empty-pattern"
            "bool-comparison"
            "redundant-pattern-bind"
          ];
        };
      };
    };
}
