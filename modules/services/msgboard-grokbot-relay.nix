{ den, ... }:
{
  den.aspects.work.server.includes = [ den.aspects.msgboard-grokbot-relay ];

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
        python = pkgs.python3.withPackages (ps: [
          ps.httpx
          (ps.toPythonModule pkgs.msgboard)
        ]);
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
          environment.BOARD_URL = "http://127.0.0.1:8765";
          serviceConfig = {
            ExecStart = "${lib.getExe python} -I ${./_msgboard-grokbot-relay.py}";
            Restart = "always";
            RestartSec = 30;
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
