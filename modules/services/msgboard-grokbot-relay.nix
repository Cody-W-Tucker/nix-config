{ den, ... }:
{
  den.aspects.work.includes = [ den.aspects.msgboard-grokbot-relay ];

  den.aspects.msgboard-grokbot-relay = {
    meta.need = "When someone writes to Grok Bot on the message board, it is woken without polling the board all the time.";

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        relay = pkgs.writeShellScriptBin "msgboard-grokbot-relay" ''
          exec ${pkgs.python3}/bin/python3 -I ${./_msgboard-grokbot-relay.py}
        '';
      in
      {
        sops.secrets = {
          "msgboard-grokbot-relay-token" = { };
          "grokbot-webhook-url" = { };
          "grokbot-webhook-secret" = { };
        };

        systemd.services.msgboard-grokbot-relay = {
          description = "Wake Grok Bot when the message board has work for it";
          wantedBy = [ "multi-user.target" ];
          after = [
            "msgboard.service"
            "network-online.target"
          ];
          wants = [ "network-online.target" ];
          unitConfig = {
            StartLimitBurst = 5;
            StartLimitIntervalSec = "1min";
          };
          environment = {
            BOARD_URL = "http://127.0.0.1:8765";
            BOARD_TOKEN_FILE = "%d/board-token";
            WEBHOOK_URL_FILE = "%d/webhook-url";
            WEBHOOK_SECRET_FILE = "%d/webhook-secret";
          };
          serviceConfig = {
            ExecStart = lib.getExe relay;
            Restart = "always";
            RestartSec = 5;
            DynamicUser = true;
            StateDirectory = "msgboard-grokbot-relay";
            StateDirectoryMode = "0700";
            UMask = "0077";
            LoadCredential = [
              "board-token:${config.sops.secrets."msgboard-grokbot-relay-token".path}"
              "webhook-url:${config.sops.secrets."grokbot-webhook-url".path}"
              "webhook-secret:${config.sops.secrets."grokbot-webhook-secret".path}"
            ];
            NoNewPrivileges = true;
            PrivateDevices = true;
            PrivateTmp = true;
            ProtectHome = true;
            ProtectSystem = "strict";
            ProtectKernelTunables = true;
            ProtectControlGroups = true;
            RestrictSUIDSGID = true;
            LockPersonality = true;
            RestrictAddressFamilies = [
              "AF_INET"
              "AF_INET6"
              "AF_UNIX"
            ];
          };
        };
      };
  };
}
