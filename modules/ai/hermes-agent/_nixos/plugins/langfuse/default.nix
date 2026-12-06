{
  config,
  lib,
  pkgs,
  ...
}:
let
  langfusePlugin = import ../lib/build-plugin.nix pkgs {
    name = "langfuse";
    rev = "a4e311e433f1470b1fec15434deea6a05e8644eb";
    hash = "sha256-q9gpwik7FUp2z6H69z5eoq7qNZYvdi6KvU7fOG796C4=";
    requiresHermes = "0.21.7";
  };
  hermesPython = config.services.hermes-agent.package.python;
  hermesPythonPackages = hermesPython.pkgs;
  langfuse415 = hermesPythonPackages.buildPythonPackage rec {
    pname = "langfuse";
    version = "4.15.2";
    format = "pyproject";
    src = pkgs.fetchPypi {
      inherit pname version;
      hash = "sha256-f4GPOMwi2rqI/c7GLSrdzuThjRr0Upl4ttB1AehraUY=";
    };
    build-system = [ hermesPythonPackages.uv-build ];
    postPatch = ''
      substituteInPlace pyproject.toml \
        --replace-fail 'uv_build>=0.11.2,<0.12.0' 'uv_build>=0.11.2'
    '';
    dependencies = [ hermesPythonPackages.backoff ];
    dontCheckRuntimeDeps = true;
    doCheck = false;
    pythonImportsCheck = [ ];
  };
in
{
  systemd.services.hermes-agent.preStart = ''
    ln -sfn ${langfusePlugin} ${config.services.hermes-agent.stateDir}/.hermes/plugins/langfuse
  '';
  playbook = {
    workarounds.hermes-langfuse-uv-build = {
      reason = "Langfuse 4.15.2 caps uv_build below 0.12 while Hermes's Python set has 0.12.x, so langfuse415 relaxes the bound. Its --replace-fail breaks the build once a newer Langfuse drops the cap.";
      upstream = "https://github.com/NousResearch/hermes-agent/issues/48576";
      reviewBy = "2027-01-15";
      breaks = "The Hermes Langfuse plugin package fails to build because its uv_build requirement is capped below the 0.12 that Hermes's Python set ships.";
      undo = "In modules/ai/hermes-agent/_nixos/plugins/langfuse/default.nix, delete the `postPatch` that runs substituteInPlace on pyproject.toml from langfuse415; delete langfuse415 entirely and put hermesPythonPackages.langfuse in extraPythonPackages only once both hermes-langfuse-uv-build and hermes-langfuse-venv-deps read obsolete.";
      obsolete = lib.versionAtLeast hermesPythonPackages.langfuse.version "4.15.2";
    };
    workarounds.hermes-langfuse-venv-deps = {
      reason = "extraPythonPackages join Hermes's sealed venv, and nixpkgs' pydantic brings annotated-types 0.7.0, which collides with the lock's 0.8.0. langfuse415 lists only backoff, the one dependency Hermes's lock lacks, and skips the runtime-deps check; the rest come from the venv.";
      upstream = "https://github.com/NousResearch/hermes-agent/commit/8b11f47bc7";
      reviewBy = "2027-01-15";
      breaks = "The Hermes Python environment fails to build because annotated-types 0.7.0 from nixpkgs' pydantic collides with the 0.8.0 in Hermes's lock.";
      undo = "In modules/ai/hermes-agent/_nixos/plugins/langfuse/default.nix, delete langfuse415's `dependencies = [ hermesPythonPackages.backoff ]` override together with `dontCheckRuntimeDeps`, and let extraPythonPackages use the nixpkgs langfuse with its regular dependencies; delete langfuse415 entirely only once both hermes-langfuse-uv-build and hermes-langfuse-venv-deps read obsolete.";
      obsolete = lib.versionAtLeast hermesPythonPackages.annotated-types.version "0.8.0";
    };
  };
  codyos.hermes-agent.egress.loopbackPorts = [ 3030 ];
  services.hermes-agent = {
    extraPlugins = lib.mkOrder 1000 [ langfusePlugin ];
    extraPythonPackages = [ langfuse415 ];
    environment.HERMES_LANGFUSE_BASE_URL = "http://127.0.0.1:3030";
  };
}
