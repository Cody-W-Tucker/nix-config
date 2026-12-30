{
  fetchurl,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (final: {
  pname = "obsidian-git";
  version = "2.45.0";
  src = fetchurl {
    url = "https://github.com/Vinzent03/obsidian-git/releases/download/${final.version}/main.js";
    hash = "sha256-UlTrAOA0C8UQQOw12QvbtWsKg40y0Qe9JZyp1qic79c=";
  };
  manifest = fetchurl {
    url = "https://github.com/Vinzent03/obsidian-git/releases/download/${final.version}/manifest.json";
    hash = "sha256-eyrRjL134Ze5g+ZDodhQUu2DHmciWYBaZdZG81dI4uM=";
  };
  styles = fetchurl {
    url = "https://github.com/Vinzent03/obsidian-git/releases/download/${final.version}/styles.css";
    hash = "sha256-+6XViRWwNPmhZmLHXr6o7h3xuh1EQa8LAimB1ZgnuzY=";
  };
  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    mkdir "$out"
    cp "$src" "$out/main.js"
    cp "$manifest" "$out/manifest.json"
    cp "$styles" "$out/styles.css"
    runHook postInstall
  '';
  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--custom-dep=manifest"
      "--custom-dep=styles"
    ];
  };
})
