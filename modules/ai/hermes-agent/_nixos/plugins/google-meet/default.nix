{
  config,
  lib,
  pkgs,
  ...
}:
let
  pyPkgs = config.services.hermes-agent.package.python.pkgs;
  # Playwright pulls typing-extensions via pyee, but the sealed Hermes venv
  # already ships the same typing-extensions. Keep the core copy and drop
  # only the duplicate from the external closure so the collision check
  # passes; at runtime the import resolves from the sealed venv.
  withoutTypingExtensions = old: {
    propagatedBuildInputs = builtins.filter (dep: (dep.pname or "") != "typing-extensions") (
      old.propagatedBuildInputs or [ ]
    );
    nativeCheckInputs = (old.nativeCheckInputs or [ ]) ++ [ pyPkgs.typing-extensions ];
    # requiredPythonModules is precomputed by toPythonModule, so an
    # overrideAttrs on propagatedBuildInputs alone leaves the stale
    # typing-extensions entry behind. Filter the precomputed closure too;
    # both the collision check and PYTHONPATH read this list.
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
