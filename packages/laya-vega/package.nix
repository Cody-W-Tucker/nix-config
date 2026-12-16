{
  unstable,
  laya-nix-src,
  cudaSupport ? false,
}:
unstable.callPackage "${laya-nix-src}/package.nix" { inherit cudaSupport; }
