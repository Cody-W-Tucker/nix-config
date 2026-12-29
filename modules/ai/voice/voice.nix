{ den, ... }:
{
  den.aspects.speak.server.includes = [ den.aspects.agent-voice ];

  den.aspects.agent-voice = {
    meta.need = {
      experience = "I send Hermes voice notes and it answers out loud, without a live call.";
      partOf = "agents";
      servedBy = [ "systemd.services.speech-history" ];
    };

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        endpoint = import ../models/_endpoint.nix;
        user = config.codyos.site.user.name;
        group = "users";

        speechHistoryState = "llama-swap/speech-history";
        speechHistoryDir = "/var/lib/${speechHistoryState}";
      in
      {
        systemd = {
          tmpfiles.rules = [ "e ${speechHistoryDir}/audio 0750 ${user} ${group} 30d -" ];

          services.speech-history = {
            description = "Speech transcript history and vocabulary";
            wantedBy = [ "multi-user.target" ];
            before = [ "llama-swap.service" ];
            serviceConfig = {
              ExecStart = lib.escapeShellArgs [
                (lib.getExe pkgs.python3)
                "${./speech-history.py}"
                "--host"
                "0.0.0.0"
                "--port"
                (toString endpoint.speechHistoryPort)
                "--state-dir"
                speechHistoryDir
                "--common-words"
                "${pkgs.scowl}/share/dict/wamerican.50"
                "--vocabulary"
                "${./_speech-vocabulary.json}"
              ];
              User = user;
              Group = group;
              Restart = "on-failure";
              ProtectSystem = "strict";
              ProtectHome = true;
              PrivateTmp = true;
              NoNewPrivileges = true;
              StateDirectory = speechHistoryState;
              StateDirectoryMode = "0750";
            };
          };
        };
        networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ endpoint.speechHistoryPort ];

        nas.backups.sqlite = [
          {
            name = "speech-history";
            source = "/var/lib/llama-swap/speech-history/history.sqlite";
          }
        ];
      };
  };
}
