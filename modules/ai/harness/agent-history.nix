{ den, ... }:
let
  beastCopy = "/mnt/backup/backups/beast-agents";
in
{
  den.aspects = {
    backups.server.includes = [ den.aspects.agent-history.server ];
    backups.desktop.includes = [ den.aspects.agent-history.client ];

    agent-history = {
      server.nixos =
        {
          config,
          inputs,
          lib,
          pkgs,
          ...
        }:
        let
          inherit (config.codyos.site) user;
          home = path: "${user.home}/${path}";
          hermesExport = "/mnt/backup/backups/hermes/state.db";
          handoff = "/run/deja-hermes-reader";
          readerGroup = "deja-hermes-reader";
          deja = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.deja-vu;
          importDeja = pkgs.writeShellApplication {
            name = "deja-import-backups";
            runtimeInputs = [
              pkgs.coreutils
              pkgs.sqlite
              deja
            ];
            text = builtins.readFile ./agent-history/import-deja.sh;
          };
        in
        {
          playbook.needs = {
            agent-history = {
              experience = "My agent sessions from beast and the NAS are in last night's backup.";
              partOf = "backups";
              servedBy = [ "environment.systemPackages.rsync" ];
            };
            session-search = {
              experience = "I and my agents can search beast's and Hermes's past sessions from the NAS the next morning.";
              partOf = "backups";
              servedBy = [ "systemd.services.deja-import-backups" ];
            };
          };

          users.groups.${readerGroup} = { };
          environment.systemPackages = [ pkgs.rsync ];

          systemd = {
            tmpfiles.rules = [
              "d ${beastCopy} 0700 ${user.name} users - -"
              "d ${handoff} 0750 root ${readerGroup} - -"
            ];
            services = {
              restic-backups-nas-files.onSuccess = [ "deja-import-backups.service" ];
              deja-import-backups = {
                description = "Index and embed the nightly Beast and Hermes session copies";
                environment = import ./_deja-embedding.nix "127.0.0.1";
                path = [ pkgs.sqlite ];
                serviceConfig = {
                  Type = "oneshot";
                  User = user.name;
                  SupplementaryGroups = [ readerGroup ];
                  StateDirectory = "deja-import-backups";
                  StateDirectoryMode = "0700";
                  UMask = "0077";
                  ReadOnlyPaths = [
                    beastCopy
                    handoff
                  ];
                  ExecStartPre = "+${pkgs.coreutils}/bin/install -p -o root -g ${readerGroup} -m 0440 ${hermesExport} ${handoff}/state.db";
                  ExecStart = [
                    "${lib.getExe importDeja} ${beastCopy} ${handoff}/state.db"
                    "${lib.getExe deja} embed"
                  ];
                  ExecStopPost = "+${pkgs.coreutils}/bin/rm -f ${handoff}/state.db";
                };
              };
            };
          };

          nas.backups.sqlite = [
            {
              name = "agent-history";
              source = home ".local/share/opencode/opencode.db";
              filename = "opencode.db";
            }
          ];

          services.restic.backups.nas-files = {
            paths = [
              beastCopy
            ]
            ++ map home [
              ".claude/projects"
              ".claude/history.jsonl"
              ".codex/sessions"
              ".pi/agent/sessions"
              ".grok/sessions"
              ".local/share/opencode/storage"
              ".local/share/deja"
            ];
            exclude = map home [
              ".grok/sessions/**/*.lock"
              ".grok/sessions/session_search.sqlite*"
            ];
          };
        };

      client.provides.to-users.homeManager =
        {
          lib,
          osConfig,
          pkgs,
          ...
        }:
        let
          push = pkgs.writeShellApplication {
            name = "agent-history-push";
            runtimeInputs = with pkgs; [
              coreutils
              openssh
              rsync
              sqlite
            ];
            text = builtins.readFile ./agent-history/push.sh;
          };
        in
        {
          playbook.needs.agent-history = {
            experience = "My agent sessions from beast and the NAS are in last night's backup.";
            partOf = "backups";
            servedBy = [
              "systemd.user.services.agent-history-push"
              "systemd.user.timers.agent-history-push"
            ];
          };

          systemd.user = {
            services.agent-history-push = {
              Unit = {
                Description = "Copy agent session history to the NAS backups";
                StartLimitBurst = 10;
                StartLimitIntervalSec = "15min";
              };
              Service = {
                Type = "oneshot";
                ExecStart = lib.getExe push;
                Environment = [ "AGENT_HISTORY_DEST=${osConfig.codyos.site.hosts.nas.lan}:${beastCopy}" ];
                Restart = "on-failure";
                RestartSec = "1min";
              };
            };
            timers.agent-history-push = {
              Unit.Description = "Copy agent session history to the NAS backups each night";
              Timer = {
                OnCalendar = "*-*-* 02:30:00";
                RandomizedDelaySec = "15m";
                Persistent = true;
              };
              Install.WantedBy = [ "timers.target" ];
            };
          };
        };
    };
  };
}
