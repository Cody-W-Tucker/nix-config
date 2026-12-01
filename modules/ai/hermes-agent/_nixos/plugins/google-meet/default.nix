{
  config,
  lib,
  pkgs,
  ...
}:
let
  googleMeet = import ../lib/build-plugin.nix pkgs {
    name = "google-meet";
    rev = "6620f7ca295d86cc622e9dc4d5817fd5a695297f";
    hash = "sha256-YxZ5+TSOeLy4JCdPPpwNwBQBLB2+WevKd8fXcjsXc7E=";
    requiresHermes = "0.23.3";
  };
in
{
  services.hermes-agent = {
    extraPlugins = [ googleMeet ];
    extraPythonPackages = [ config.services.hermes-agent.package.python.pkgs.playwright ];
    settings.browser.executable_path = lib.getExe pkgs.chromium;
  };
}
