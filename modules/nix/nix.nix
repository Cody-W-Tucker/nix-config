{ den, inputs, ... }:
{
  den = {
    aspects.nix = {
      nixos =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        {
          nixpkgs.config.allowUnfree = true;

          sops = {
            secrets."github-nix-secrets-read" = { };
            templates."nix-access-tokens.conf" = {
              content = ''
                access-tokens = github.com=${config.sops.placeholder."github-nix-secrets-read"}
              '';
              owner = "root";
              group = "wheel";
              mode = "0440";
            };
          };

          nix = {
            channel.enable = false;
            extraOptions = ''
              !include ${config.sops.templates."nix-access-tokens.conf".path}
            '';
            settings = {
              experimental-features = [
                "nix-command"
                "flakes"
              ];
              extra-substituters = lib.mkBefore [
                "https://cache.numtide.com"
                "https://nix-community.cachix.org"
              ];
              extra-trusted-public-keys = lib.mkBefore [
                "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
                "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
              ];
            };
            optimise.automatic = true;
            gc = {
              automatic = true;
              dates = "weekly";
              options = "--delete-older-than 7d";
            };
          };

          environment.systemPackages = [
            pkgs.check-imports
            pkgs.update
          ];

          programs.command-not-found = {
            enable = true;
            dbPath = pkgs.callPackage "${inputs.flake-programs-sqlite}/programs-sqlite.nix" {
              nixpkgsRev = config.system.nixos.revision;
            };
          };
        };

      homeManager.programs.zsh.shellAliases = {
        upgrade = ''
          cd /etc/nixos &&
          sudo nix flake update &&
          sudo nixos-rebuild switch
        '';
        gcCleanup = "sudo nix-collect-garbage -d && nix-collect-garbage -d && sudo /run/current-system/bin/switch-to-configuration boot";
      };

      overlay.nixos =
        {
          host,
          lib,
          self,
          ...
        }:
        let
          stableDeno = inputs.nixpkgs.legacyPackages.${host.system}.deno;
        in
        lib.mkMerge [
          { nixpkgs.overlays = [ self.overlays.default ]; }

          (lib.mkIf (host.channel == "stable") {
            nixpkgs.overlays = [ (final: _: { inherit (final.unstable) deno; }) ];

            codyos.workarounds.stable-deno-unstable = {
              reason = "Stable's backported deno ${stableDeno.version} pins a rusty-v8 that stable's gn cannot build, so the stable overlay replaces deno (used by music-assistant and yt-dlp) with unstable's.";
              upstream = "https://github.com/NixOS/nixpkgs/issues/594759";
              reviewBy = "2026-12-31";
              obsolete = stableDeno.version != "2.9.8";
            };
          })
        ];
    };

    default.includes = [ den.aspects.nix ];
    schema.host.includes = [ den.aspects.nix.overlay ];
  };
}
