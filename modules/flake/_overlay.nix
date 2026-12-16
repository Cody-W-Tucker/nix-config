{ inputs }:
final: prev:
prev.lib.packagesFromDirectoryRecursive {
  inherit (final) callPackage;
  directory = ../../packages;
}
// {
  laya-nix-src = inputs.laya-nix.outPath;
  unstable =
    if toString prev.path == inputs.nixpkgs-unstable.outPath then
      final
    else
      import inputs.nixpkgs-unstable {
        inherit (prev.stdenv.hostPlatform) system;
        inherit (prev) config;
      };
}
