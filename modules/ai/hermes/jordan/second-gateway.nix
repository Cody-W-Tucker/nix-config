{ inputs, ... }:
{
  den.aspects.hermes-jordan.nixos =
    {
      config,
      lib,
      mkNginxVhost,
      pkgs,
      ...
    }:
    let
      upstream = import "${inputs.hermes-agent}/nix/moduleCommon.nix" { inherit lib; };
      cfg = config.services.hermes-jordan;
      user = "hermes-jordan";
      stateDir = "/var/lib/${user}";
      gateway =
        import ../_gateway.nix
          {
            inherit
              config
              inputs
              lib
              mkNginxVhost
              pkgs
              ;
          }
          {
            inherit user stateDir;
            inherit (cfg) extraPlugins;
            subdomain = user;
            webappPort = 9120;
            apiPort = 8643;
            hindsight.bank_id = "jordan";
          };
      inherit (gateway) hermesHome;

      asJordansUser = "${pkgs.util-linux}/bin/setpriv --reuid=${user} --regid=${user} --init-groups ${pkgs.coreutils}/bin/env -C / ";
      installConfigSecretsAndPlugins = upstream.mkStateScript {
        inherit cfg hermesHome pkgs;
        inherit (cfg) workingDirectory;
        owner = "${user}:${user}";
        run = asJordansUser;
        pipeSources = true;
        stateDirs = upstream.stateSubdirs;
        modes = {
          config = "0600";
          env = "0600";
          managed = "0644";
          auth = "0600";
          document = "0600";
        };
      };
      foldersOnlyJordanCanOpen = [
        hermesHome
        cfg.workingDirectory
      ]
      ++ map (folder: "${hermesHome}/${folder}") upstream.stateSubdirs;

      waitForUserManagerThatRunsCronJobs = ''
        for _ in $(seq 1 50); do
          [ -S "/run/user/$(id -u)/bus" ] && break
          sleep 0.2
        done
      '';
    in
    {
      options.services.hermes-jordan = removeAttrs (upstream.sharedOptions {
        defaultPackage = upstream.effectivePackage config.services.hermes-agent;
        defaultPackageText = "config.services.hermes-agent.package";
        defaultWorkingDirectory = "${stateDir}/workspace";
        defaultWorkingDirectoryText = "${stateDir}/workspace";
      }) [ "enable" ];

      config = lib.mkMerge [
        gateway.webAddressAndBackups
        {
          services.hermes-jordan = lib.mkMerge [
            gateway.hermes
            { settings.mcp_servers = upstream.mcpServersToConfig cfg.mcpServers; }
          ];

          users.groups.${user} = { };
          users.users.${user} = {
            isSystemUser = true;
            group = user;
            home = stateDir;
            createHome = true;
            shell = pkgs.bashInteractive;
            linger = true;
            packages = cfg.extraPackages;
          };

          system.activationScripts.hermes-jordan-install-config =
            lib.stringAfter
              ([ "users" ] ++ lib.optional (config.system.activationScripts ? setupSecrets) "setupSecrets")
              ''
                install -d -o ${user} -g ${user} -m 0700 ${stateDir}
                ${installConfigSecretsAndPlugins}
                ${asJordansUser}chmod 0700 ${lib.escapeShellArgs foldersOnlyJordanCanOpen}
              '';

          systemd.services.${user} = {
            description = "Hermes Agent Gateway for Jordan";
            wantedBy = [ "multi-user.target" ];
            after = [
              "network-online.target"
              "linger-users.service"
            ];
            wants = [
              "network-online.target"
              "linger-users.service"
            ];
            environment = upstream.processEnvironment { inherit hermesHome; };
            path = upstream.processPath { inherit cfg pkgs; };
            preStart = ''
              ${gateway.linkHindsightPlugin}
              ${waitForUserManagerThatRunsCronJobs}
            '';
            serviceConfig = {
              User = user;
              Group = user;
              WorkingDirectory = cfg.workingDirectory;
              ExecStart = lib.escapeShellArgs (upstream.gatewayArgv cfg);
              Restart = cfg.restart;
              RestartSec = cfg.restartSec;
              TimeoutStopSec = gateway.secondsToFinishRunningJobs;
              UMask = "0077";
              NoNewPrivileges = true;
              ProtectSystem = "strict";
              PrivateTmp = true;
              ReadWritePaths = [ stateDir ];
            };
          };
        }
      ];
    };
}
