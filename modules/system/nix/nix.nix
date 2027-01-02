{ den, inputs, ... }:
{
  den = {
    aspects.system-updates = {
      includes = [ den.aspects.nix ];
      client.includes = [ den.aspects.system-updates ];
      builder.includes = [ den.aspects.system-updates ];
    };
    schema.host.includes = [ den.aspects.nix.overlay ];

    aspects.nix = {
      nixos =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        {
          kintsugi.needs.update = {
            experience = "I bring a machine up to the latest main with one command, when I choose.";
            partOf = "nightly-build";
            servedBy = [ "environment.systemPackages.update" ];
          };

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

          nixpkgs.config.allowUnfree = true;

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
              narinfo-cache-negative-ttl = 604800;
              extra-substituters = lib.mkBefore [
                "https://cache.numtide.com"
                "https://horae.cachix.org"
                "https://nix-community.cachix.org"
              ];
              extra-trusted-public-keys = lib.mkBefore [
                "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
                "horae.cachix.org-1:TvN7wUWS/9SEUawZKAOJUC1Qu2F/m3XRPLkU+St6hsg="
                "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
              ];
            };
            optimise = {
              automatic = true;
              dates = [ "Mon 03:45" ];
            };
            gc = {
              automatic = !config.services.harmonia.gc.automatic;
              dates = "weekly";
              options = "--delete-older-than 7d";
            };
          };

          system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
          environment.systemPackages = [ pkgs.update ];
        };

      provides.to-users.homeManager.programs.zsh.shellAliases = {
        gcCleanup = "sudo nix-collect-garbage -d && nix-collect-garbage -d && sudo /run/current-system/bin/switch-to-configuration boot";
      };

      overlay.nixos = { self, ... }: {
        nixpkgs.overlays = [ self.overlays.default ];
      };
    };

  };
}
