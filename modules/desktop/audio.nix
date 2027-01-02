{ den, ... }:
{
  den.aspects.desktop.includes = [ den.aspects.audio ];

  den.aspects.audio = {
    nixos =
      {
        inputs,
        lib,
        pkgs,
        ...
      }:
      {
        kintsugi.needs.pixel-buds = {
          experience = "My Pixel Buds pair with the desktop, I set their noise cancelling and multipoint, and their buttons control playback.";
          servedBy = [
            "services.blueman"
            "environment.systemPackages.pbpctrl"
          ];
        };

        kintsugi.workarounds.pbpctrl-from-stable = {
          reason = "environment.systemPackages.pbpctrl takes pbpctrl from stable nixpkgs because unstable's pbpctrl ${pkgs.pbpctrl.version} vendors bluer 0.17.3, which no longer compiles under unstable's Rust ${pkgs.rustc.version} (E0277, Rust type-inference change rust-lang/rust#148922); stable's Rust ${
            inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.rustc.version
          } still builds it. Obsolete once unstable ships a pbpctrl whose vendored bluer is fixed, signalled by a pbpctrl release past ${pkgs.pbpctrl.version}.";
          upstream = "https://github.com/rust-lang/rust/issues/148922";
          reviewBy = "2027-06-28";
          breaks = "Building Beast fails compiling pbpctrl, so Beast cannot be built and its Pixel Buds noise cancelling and multipoint cannot be set on-device.";
          undo = "In modules/desktop/audio.nix, restore environment.systemPackages = [ pkgs.pbpctrl ]; and delete this kintsugi.workarounds.pbpctrl-from-stable entry.";
          keeps = "pixel-buds";
          obsolete = lib.versionAtLeast pkgs.pbpctrl.version "0.1.9";
        };

        environment.systemPackages = [
          inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.pbpctrl
        ];

        services.pipewire = {
          enable = true;
          alsa = {
            enable = true;
            support32Bit = true;
          };
          pulse.enable = true;
          extraLadspaPackages = [ pkgs.deepfilternet ];
          extraConfig.pipewire."99-deepfilter" = {
            "context.modules" = [
              {
                name = "libpipewire-module-filter-chain";
                args = {
                  "node.description" = "Noise Canceling source";
                  "media.name" = "Noise Canceling source";
                  "filter.graph" = {
                    nodes = [
                      {
                        type = "ladspa";
                        name = "deepfilter";
                        plugin = "libdeep_filter_ladspa";
                        label = "deep_filter_mono";
                        control."Attenuation Limit (dB)" = 100.0;
                      }
                    ];
                  };
                  "capture.props" = {
                    "node.name" = "capture.deepfilter_source";
                    "node.passive" = true;
                    "audio.rate" = 48000;
                    "audio.position" = [ "MONO" ];
                  };
                  "playback.props" = {
                    "node.name" = "deepfilter_source";
                    "media.class" = "Audio/Source";
                    "audio.rate" = 48000;
                    "audio.position" = [ "MONO" ];
                  };
                };
              }
            ];
          };
          extraConfig.pipewire-pulse."99-games"."stream.rules" = [
            {
              matches = [
                { "application.process.binary" = "~wine.*"; }
                { "media.role" = "Game"; }
              ];
              actions.update-props."node.name" = "unlevelled-game";
            }
          ];
          wireplumber = {
            extraConfig = {
              "bluetooth" = {
                "wireplumber.settings" = {
                  "bluetooth.autoswitch-to-headset-profile" = false;
                };
                "monitor.bluez.properties" = {
                  "bluez5.roles" = [
                    "a2dp_sink"
                    "a2dp_source"
                  ];
                  "bluez5.codecs" = [ "aac" ];
                  "bluez5.hfphsp-backend" = "native";
                  "bluez5.a2dp.aac.bitratemode" = "hq";
                };
              };
              "bluetooth-seat-monitoring" = {
                "wireplumber.profiles".main."monitor.bluez.seat-monitoring" = "disabled";
              };
              "bluetooth-device-profile" = {
                "monitor.bluez.rules" = [
                  {
                    matches = [ { "device.name" = "~bluez_card.*"; } ];
                    actions.update-props."device.profile" = "a2dp-sink";
                  }
                ];
              };
            };
          };
        };

        security.rtkit = {
          enable = true;
          args = [ "--rttime-usec-max=10000000" ];
        };

        hardware.bluetooth = {
          enable = true;
          settings.General = {
            ControllerMode = "bredr";
            FastConnectable = true;
            JustWorksRepairing = "always";
            MultiProfile = "multiple";
          };
        };

        services.blueman.enable = true;
      };

    provides.to-users.homeManager = {
      kintsugi.needs.steady-volume = {
        experience = "Every app, video and song plays at about the same loudness, so my headset volume is the only control I touch.";
        servedBy = [ "services.easyeffects" ];
      };

      kintsugi.workarounds.pipewire-spin-kills-easyeffects = {
        reason = "When a browser stream stops or starts, PipeWire can run a client's audio thread without pause for seconds, and the kernel kills EasyEffects at rtkit's default 200 ms real-time limit. security.rtkit.args raises that limit to 10 s, just above the longest spin in the upstream report (9.78 s). obsolete stays false because no PipeWire release is known to fix it.";
        upstream = "https://gitlab.freedesktop.org/pipewire/pipewire/-/work_items/5576";
        reviewBy = "2027-03-01";
        breaks = "Pausing a video or song kills EasyEffects (status=9/KILL), so levelling drops out for five seconds until systemd restarts it.";
        undo = "In modules/desktop/audio.nix, delete args from security.rtkit and delete this kintsugi.workarounds.pipewire-spin-kills-easyeffects entry.";
        keeps = "steady-volume";
      };

      services.easyeffects = {
        enable = true;
        preset.output = "everyday";
        settings = {
          EffectsPipelines = {
            processAllInputs = false;
            processAllOutputs = true;
          };
          StreamInputs = {
            useDefaultInputDevice = false;
            inputDevice = "none";
          };
        };
        extraPresets.everyday.output = {
          blocklist = [ "unlevelled-game" ];
          plugins_order = [
            "autogain#0"
            "compressor#0"
            "limiter#0"
          ];
          "autogain#0" = {
            target = -18.0;
            reference = "Geometric Mean (SI)";
            maximum-history = 15;
            silence-threshold = -50.0;
          };
          "compressor#0" = {
            mode = "Downward";
            threshold = -18.0;
            ratio = 2.0;
            knee = -6.0;
            attack = 20.0;
            release = 250.0;
            sidechain.mode = "RMS";
          };
          "limiter#0" = {
            threshold = -1.0;
            gain-boost = false;
          };
        };
      };
    };
  };
}
