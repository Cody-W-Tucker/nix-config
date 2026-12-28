{
  den,
  inputs,
  ...
}:
{
  den.aspects.beast.includes = [ den.aspects.hermes-cody.desktop ];

  den.aspects.hermes-cody.desktop.provides.to-users.homeManager =
    { pkgs, ... }:
    let
      hermesPackage = inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
        pmPackages = pkgs.lib.filterAttrs (_: pkgs.lib.isDerivation) (
          pkgs.unstable.callPackage "${inputs.hermes-agent}/nix/pm-packages.nix" {
            patchelf = pkgs.unstable.patchelfUnstable // {
              overrideAttrs = _: pkgs.unstable.patchelfUnstable;
            };
          }
        );
      };
      inherit (hermesPackage) hermesDesktop;
    in
    {
      playbook.needs.hermes-cody = {
        experience = "I ask Hermes from the desktop app or Discord, and it runs scheduled jobs and client work across my Google Workspace, notes and past sessions.";
        partOf = "agents";
        servedBy = [ "home.packages.hermes-desktop" ];
      };

      playbook.workarounds.hermes-desktop-patchelf = {
        reason = "Hermes's pm-packages wrap patchelf in patchelfFixed, which backports NixOS/patchelf#672; nixpkgs' patchelf 0.19.3 already contains it, so the patch no longer applies. hermesPackage swaps in patchelfUnstable, whose overrideAttrs ignores the backport. Obsolete once pm-packages.nix, given nixpkgs' own patchelf, no longer adds that patch.";
        upstream = "https://github.com/NousResearch/hermes-agent/pull/152542";
        reviewBy = "2027-01-15";
        breaks = "Building Hermes Desktop fails because the patchelf patch Hermes backports does not apply.";
        undo = "In modules/agents/_hermes-cody/desktop.nix, delete the `hermesPackage` binding with its pmPackages override (patchelf = pkgs.unstable.patchelfUnstable // ...) and take `hermesDesktop` from `inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default` directly.";
        obsolete =
          !pkgs.lib.any
            (
              dep:
              pkgs.lib.any (patch: pkgs.lib.hasInfix "header-load-overlap" (patch.name or "")) (
                dep.patches or [ ]
              )
            )
            (pkgs.unstable.callPackage "${inputs.hermes-agent}/nix/pm-packages.nix" { })
            .python.nativeBuildInputs;
      };

      home.packages = [
        (
          (hermesDesktop.override {
            extraEnv = {
              ELECTRON_OZONE_PLATFORM_HINT = "wayland";
              HERMES_DESKTOP_NVIDIA_SWIFTSHADER = "0";
              HERMES_DESKTOP_HERMES = "";
              HERMES_DESKTOP_IGNORE_EXISTING = "1";
            };
          }).overrideAttrs
            (old: {
              postFixup = (old.postFixup or "") + ''
                wrapProgram "$out/bin/hermes-desktop" \
                  --add-flags "--disable-features=Vulkan"
              '';
            })
        )
      ];
    };
}
