{ inputs, pkgs }:
let
  inherit (pkgs) lib;
  pmPackages = "${inputs.hermes-agent}/nix/pm-packages.nix";
in
{
  pmPackages = lib.filterAttrs (_: lib.isDerivation) (
    pkgs.unstable.callPackage pmPackages {
      patchelf = pkgs.unstable.patchelfUnstable // {
        overrideAttrs = _: pkgs.unstable.patchelfUnstable;
      };
    }
  );

  workaround = {
    reason = "Hermes's pm-packages wrap patchelf in patchelfFixed, which backports NixOS/patchelf#672; nixpkgs' patchelf 0.19.3 already contains it, so the patch no longer applies. pmPackages in modules/ai/hermes/_patchelf.nix swaps in patchelfUnstable, whose overrideAttrs ignores the backport. Obsolete once pm-packages.nix, given nixpkgs' own patchelf, no longer adds that patch.";
    upstream = "https://github.com/NousResearch/hermes-agent/pull/152542";
    reviewBy = "2027-01-15";
    undo = "Delete modules/ai/hermes/_patchelf.nix and, in hermes.nix and hermes-desktop.nix beside it, the `patchelf` binding, the `inherit (patchelf) pmPackages;` override argument and the playbook.workarounds entry built from `patchelf.workaround`.";
    files = [ "modules/ai/hermes/_patchelf.nix" ];
    obsolete =
      !lib.any (
        dep: lib.any (patch: lib.hasInfix "header-load-overlap" (patch.name or "")) (dep.patches or [ ])
      ) (pkgs.unstable.callPackage pmPackages { }).python.nativeBuildInputs;
  };
}
