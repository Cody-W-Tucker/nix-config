{ inputs, pkgs }:
let
  inherit (pkgs) lib;
  pmPackages = "${inputs.hermes-agent}/nix/pm-packages.nix";
in
{
  package = inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
    pmPackages = lib.attrsets.filterAttrs (_: lib.attrsets.isDerivation) (
      pkgs.unstable.callPackage pmPackages {
        patchelf = pkgs.unstable.patchelfUnstable // {
          overrideAttrs = _: pkgs.unstable.patchelfUnstable;
        };
      }
    );
  };

  patchelfWorkaround = {
    reason = "Hermes's pm-packages wrap patchelf in patchelfFixed, which backports NixOS/patchelf#672; nixpkgs' patchelf 0.19.3 already contains it, so the patch no longer applies. pmPackages in modules/ai/hermes/_package.nix swaps in patchelfUnstable, whose overrideAttrs ignores the backport. Obsolete once pm-packages.nix, given nixpkgs' own patchelf, no longer adds that patch.";
    upstream = "https://github.com/NousResearch/hermes-agent/pull/152542";
    reviewBy = "2027-01-15";
    undo = "Delete modules/ai/hermes/_package.nix. In hermes.nix and hermes-desktop.nix beside it, use inputs.hermes-agent.packages.<system>.default instead of `hermes.package` and delete the kintsugi.workarounds entry built from `hermes.patchelfWorkaround`.";
    keeps = "hermes-cody";
    files = [ "modules/ai/hermes/_package.nix" ];
    obsolete =
      !lib.lists.any (
        dep:
        lib.lists.any (patch: lib.strings.hasInfix "header-load-overlap" (patch.name or "")) (
          dep.patches or [ ]
        )
      ) (pkgs.unstable.callPackage pmPackages { }).python.nativeBuildInputs;
  };
}
