{ den, inputs, ... }:
{
  den.aspects.agents.desktop.includes = [ den.aspects.hermes-desktop ];

  den.aspects.hermes-desktop.provides.to-users.homeManager =
    { pkgs, ... }:
    let
      patchelf = import ./_patchelf.nix { inherit inputs pkgs; };
      inherit
        (inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
          inherit (patchelf) pmPackages;
        })
        hermesDesktop
        ;
    in
    {
      playbook.needs.hermes-cody = {
        experience = "I ask Hermes from the desktop app or Discord, and it runs scheduled jobs and client work across my Google Workspace, notes and past sessions.";
        partOf = "agents";
        servedBy = [ "home.packages.hermes-desktop" ];
      };

      playbook.workarounds = {
        hermes-desktop-patchelf = patchelf.workaround // {
          breaks = "Building Hermes Desktop fails because the patchelf patch Hermes backports does not apply.";
        };
        hermes-desktop-remote-only = {
          reason = "Hermes lives on the NAS, but upstream's Nix launcher points HERMES_DESKTOP_HERMES at a local Hermes, and Desktop then keeps a local gateway running beside the remote one. extraEnv clears that path and sets HERMES_DESKTOP_IGNORE_EXISTING, so Desktop finds no local install. Upstream has a remote-only build (install stamp payload `light`), but its Nix package always stamps `bootstrap`. No reliable signal marks the day Nix offers it, so this waits for the review date.";
          upstream = "https://github.com/NousResearch/hermes-agent/blob/main/nix/desktop.nix";
          reviewBy = "2027-03-31";
          breaks = "Hermes Desktop starts a second Hermes on beast, with its own chats and gateway.";
          undo = "In modules/ai/hermes/hermes-desktop.nix, replace the extraEnv override with upstream's remote-only option and delete this entry.";
          keeps = "hermes-cody";
        };
      };

      home.packages = [
        (hermesDesktop.override {
          extraEnv = {
            HERMES_DESKTOP_HERMES = "";
            HERMES_DESKTOP_IGNORE_EXISTING = "1";
          };
        })
      ];
    };
}
