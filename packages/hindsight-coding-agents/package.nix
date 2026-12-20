{
  fetchzip,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (final: {
  pname = "hindsight-coding-agents";
  version = "0.9.1";
  src = fetchzip {
    url = "https://registry.npmjs.org/@vectorize-io/hindsight-coding-agents/-/hindsight-coding-agents-${final.version}.tgz";
    hash = "sha256-jW5XsWAiIcUckEw0PVrs1ESEDOENQjjLCklM9L5PyRE=";
  };
  dontBuild = true;
  installPhase = "cp -r . $out";
  passthru.updateScript = nix-update-script { };
})
