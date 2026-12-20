{
  fetchzip,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (final: {
  pname = "obsidian-linter";
  version = "1.30.0";
  src = fetchzip {
    url = "https://github.com/platers/obsidian-linter/releases/download/${final.version}/obsidian-linter.zip";
    hash = "sha256-GlfRvFoH33W8T1I3hiZmZHzy99DazJRMgu13ufIOoyg=";
  };
  dontBuild = true;
  installPhase = "cp -r . $out";
  passthru.updateScript = nix-update-script { };
})
