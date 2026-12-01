{
  config,
  lib,
  pkgs,
  ...
}:
let
  pyPkgs = config.services.hermes-agent.package.python.pkgs;
  withoutTypingExtensions = old: {
    propagatedBuildInputs = builtins.filter (dep: (dep.pname or "") != "typing-extensions") (
      old.propagatedBuildInputs or [ ]
    );
    nativeCheckInputs = (old.nativeCheckInputs or [ ]) ++ [ pyPkgs.typing-extensions ];
    passthru = old.passthru // {
      requiredPythonModules = builtins.filter (dep: (dep.pname or "") != "typing-extensions") (
        old.passthru.requiredPythonModules or [ ]
      );
    };
  };
  pyeeWithoutTypingExtensions = pyPkgs.pyee.overrideAttrs withoutTypingExtensions;
  playwrightWithoutTypingExtensions =
    (pyPkgs.playwright.override { pyee = pyeeWithoutTypingExtensions; }).overrideAttrs
      withoutTypingExtensions;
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
    extraPythonPackages = [ playwrightWithoutTypingExtensions ];
    settings.browser.executable_path = lib.getExe pkgs.chromium;
  };
}
