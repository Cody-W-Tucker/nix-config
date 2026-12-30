{
  fetchurl,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (final: {
  pname = "obsidian-rollover-daily-todos";
  version = "1.2.0";
  src = fetchurl {
    url = "https://github.com/lumoe/obsidian-rollover-daily-todos/releases/download/${final.version}/main.js";
    hash = "sha256-TwgpNjyVgHnqAioVScLq59iB4axgpB3x/I7J/9m8Ock=";
  };
  manifest = fetchurl {
    url = "https://github.com/lumoe/obsidian-rollover-daily-todos/releases/download/${final.version}/manifest.json";
    hash = "sha256-m1JvPjwSFF3kKAlils5gFbztfGK6kQpbC3kDQMUQH8E=";
  };
  versions = fetchurl {
    url = "https://github.com/lumoe/obsidian-rollover-daily-todos/releases/download/${final.version}/versions.json";
    hash = "sha256-8oIWEqT4PYeeIyhVzLqSUNpp4SSK19GlAuo52RRD8gs=";
  };
  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    mkdir "$out"
    cp "$src" "$out/main.js"
    cp "$manifest" "$out/manifest.json"
    cp "$versions" "$out/versions.json"
    runHook postInstall
  '';
  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--custom-dep=manifest"
      "--custom-dep=versions"
    ];
  };
})
