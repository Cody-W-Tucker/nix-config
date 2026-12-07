{ den, ... }:
let
  beastCopy = "/mnt/backup/backups/beast-agents";
in
{
  den.aspects = {
    nas.includes = [ den.aspects.agent-history.server ];
    beast.includes = [ den.aspects.agent-history.client ];

    agent-history = {
      server.nixos =
        { config, pkgs, ... }:
        let
          inherit (config.codyos.site) user;
          home = path: "${user.home}/${path}";
        in
        {
          playbook.needs.agent-history = {
            experience = "My agent sessions from both machines are in last night's backup.";
            partOf = "backups";
            servedBy = [ "environment.systemPackages.rsync" ];
          };

          environment.systemPackages = [ pkgs.rsync ];
          systemd.tmpfiles.rules = [ "d ${beastCopy} 0700 ${user.name} users - -" ];

          nas.backups = {
            sqlite = [
              {
                name = "agent-history";
                source = home ".local/share/opencode/opencode.db";
                filename = "opencode.db";
              }
            ];
            dataDirectories = [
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
          };

          services.restic.backups.nas-files.exclude = [
            (home ".grok/sessions/**/*.lock")
            (home ".grok/sessions/session_search.sqlite*")
          ];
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
            experience = "My agent sessions from both machines are in last night's backup.";
            partOf = "backups";
            servedBy = [
              "systemd.user.services.agent-history-push"
              "systemd.user.timers.agent-history-push"
            ];
          };

          systemd.user = {
            services.agent-history-push = {
              Unit.Description = "Copy agent session history to the NAS backups";
              Service = {
                Type = "oneshot";
                ExecStart = lib.getExe push;
                Environment = [ "AGENT_HISTORY_DEST=${osConfig.codyos.site.hosts.nas.lan}:${beastCopy}" ];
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
