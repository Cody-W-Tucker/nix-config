{
  fetchurl,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (final: {
  pname = "obsidian-git";
  version = "2.41.1";
  src = fetchurl {
    url = "https://github.com/Vinzent03/obsidian-git/releases/download/${final.version}/main.js";
    hash = "sha256-KKGK/KsdLxUqDTyJr/OOKpetC+GuqvmWMGEyM7vsbBs=";
  };
  manifest = fetchurl {
    url = "https://github.com/Vinzent03/obsidian-git/releases/download/${final.version}/manifest.json";
    hash = "sha256-XU0PQRUYY2wdKkgxQlqONIe5JbW9QTvgyiLm3jilk/c=";
  };
  styles = fetchurl {
    url = "https://github.com/Vinzent03/obsidian-git/releases/download/${final.version}/styles.css";
    hash = "sha256-v6j71F/kn/NA/bGWuEut1jGu3l1vlnQPM26nec1EEAU=";
  };
  dontUnpack = true;
  installPhase = ''
    mkdir "$out"
    cp "$src" "$out/main.js"
    cp "$manifest" "$out/manifest.json"
    cp "$styles" "$out/styles.css"
  '';
  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--custom-dep=manifest"
      "--custom-dep=styles"
    ];
  };
})
