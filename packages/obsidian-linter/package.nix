{
  fetchzip,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (final: {
  pname = "obsidian-linter";
  version = "1.35.0";
  src = fetchzip {
    url = "https://github.com/platers/obsidian-linter/releases/download/${final.version}/obsidian-linter.zip";
    hash = "sha256-bwvlQ2WVQESif/mB0yXpLoggZ3wcGozrMxK/EozJmV0=";
  };
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    cp -r . $out
    runHook postInstall
  '';
  passthru.updateScript = nix-update-script { };
})
