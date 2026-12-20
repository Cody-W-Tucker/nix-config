{ pkgs }:
pkgs.treefmt.withConfig {
  runtimeInputs = [
    pkgs.nixfmt
    pkgs.ruff
    pkgs.shfmt
  ];
  settings = {
    on-unmatched = "info";
    formatter = {
      nixfmt = {
        command = "nixfmt";
        includes = [ "*.nix" ];
      };
      ruff-format = {
        command = "ruff";
        options = [ "format" ];
        includes = [ "*.py" ];
      };
      shfmt = {
        command = "shfmt";
        options = [
          "--write"
          "--indent"
          "2"
          "--case-indent"
        ];
        includes = [ "*.sh" ];
      };
    };
  };
}
