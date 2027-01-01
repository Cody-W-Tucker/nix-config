{ den, ... }:
{
  den.aspects = {
    harness.server.includes = [ den.aspects.langfuse ];

    langfuse = {
      meta.need = {
        experience = "I see my agents' traces in one place and can judge whether the harnesses and Hermes are working well.";
        partOf = "monitoring";
        alerts = import ./_alerts.nix;
        servedBy = [
          "systemd.services.langfuse-clickhouse-backup"
          "systemd.services.langfuse-postgres-backup"
        ];
      };

      includes = [ den.aspects.docker ];

      nixos =
        {
          config,
          inputs,
          lib,
          mkNginxVhost,
          pkgs,
          ...
        }:

        let
          inherit (config.codyos.site) domain lan;
          endpoint = import ../models/_endpoint.nix;
          network = "langfuse";
          bridge = "br-langfuse";
          minioPort = 19000;
          memoryObserve =
            inputs.cognitive-assistant.packages.${pkgs.stdenv.hostPlatform.system}.memory-observe;
          modeRadar = inputs.cognitive-assistant.packages.${pkgs.stdenv.hostPlatform.system}.mode-radar;
        in
        {
          imports = [
            ./_monitoring.nix
            (inputs.cognitive-assistant.lib.harness.otel {
              endpoint = "http://127.0.0.1:3030";
            })
          ];

          codyos.homepage.cards.Langfuse = {
            group = "System";
            order = 40;
            card = {
              href = "https://langfuse.${domain}";
              icon = "https://langfuse.${domain}/favicon.ico";
              description = "LLM Observability";
            };
          };

          sops = {
            secrets."langfuse-env" = { };
            secrets."opencode-langfuse-env" = {
              restartUnits = [
                "opentelemetry-collector-langfuse-auth.service"
                "opentelemetry-collector.service"
              ];
            };
            templates."langfuse-memory-env" = {
              content = ''
                ${config.sops.placeholder."opencode-langfuse-env"}
                LANGFUSE_BASE_URL=https://langfuse.${domain}
              '';
            };
          };

          systemd = {
            tmpfiles.rules = [
              "d /mnt/appdata/langfuse/postgres 0700 999 999 -"
              "d /mnt/appdata/langfuse/clickhouse 0700 101 101 -"
              "d /mnt/appdata/langfuse/clickhouse-logs 0700 101 101 -"
              "d /mnt/appdata/langfuse/redis 0700 999 999 -"
              "d /mnt/appdata/langfuse/minio 0777 root root -"
            ];

            services =
              (lib.mapAttrs'
                (
                  name: ready:
                  lib.nameValuePair "docker-${name}" {
                    after = [ "docker-network-langfuse.service" ];
                    requires = [ "docker-network-langfuse.service" ];
                    partOf = [ "docker-network-langfuse.service" ];
                    postStart = lib.mkIf (ready != null) ''
                      until docker exec ${name} ${ready} >/dev/null 2>&1; do
                        kill -0 "$MAINPID"
                        sleep 1
                      done
                    '';
                  }
                )
                {
                  langfuse-web = null;
                  langfuse-worker = null;
                  postgres = "pg_isready --host 127.0.0.1 --username postgres";
                  clickhouse = "clickhouse-client --query 'SELECT 1'";
                  minio = ''sh -c 'mc alias set local http://127.0.0.1:9000 "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD" && mc ls local/langfuse' '';
                  redis = "redis-cli ping";
                }
              )
              // {
                docker-network-langfuse = {
                  path = [ pkgs.docker ];
                  after = [
                    "docker.service"
                    "docker.socket"
                  ];
                  requires = [ "docker.service" ];
                  stopIfChanged = false;
                  serviceConfig = {
                    Type = "oneshot";
                    RemainAfterExit = true;
                    ExecStop = "docker network rm -f ${network}";
                  };
                  script = ''
                    set -eu
                    if docker network inspect ${network} >/dev/null 2>&1; then
                      current_bridge="$(docker network inspect ${network} --format '{{ index .Options "com.docker.network.bridge.name" }}')"
                      if [ "$current_bridge" != "${bridge}" ]; then
                        docker network rm -f ${network}
                      fi
                    fi
                    if ! docker network inspect ${network} >/dev/null 2>&1; then
                      docker network create \
                        --driver bridge \
                        --opt "com.docker.network.bridge.name=${bridge}" \
                        ${network} >/dev/null
                    fi
                  '';
                  wantedBy = [ "multi-user.target" ];
                };
                langfuse-memory-scores = {
                  description = "Create deterministic Langfuse scores for recent memory observations";
                  serviceConfig = {
                    Type = "oneshot";
                    ExecStart = "${memoryObserve}/bin/memory-observe --hours 3 --apply";
                    TimeoutStartSec = "15min";
                    EnvironmentFile = config.sops.templates."langfuse-memory-env".path;
                    DynamicUser = true;
                    UMask = "0077";
                    NoNewPrivileges = true;
                    PrivateDevices = true;
                    PrivateTmp = true;
                    ProtectHome = true;
                    ProtectSystem = "strict";
                  };
                };
                langfuse-mode-radar = {
                  description = "Classify recent Langfuse turns with local Laya after hours";
                  wants = [
                    "laya.service"
                    "docker-langfuse-web.service"
                  ];
                  after = [
                    "laya.service"
                    "docker-langfuse-web.service"
                  ];
                  serviceConfig = {
                    Type = "oneshot";
                    ExecStart = "${modeRadar}/bin/mode-radar --hours 48 --laya-url http://127.0.0.1:${toString endpoint.layaPort}";
                    TimeoutStartSec = "25min";
                    EnvironmentFile = config.sops.templates."langfuse-memory-env".path;
                    DynamicUser = true;
                    UMask = "0077";
                    NoNewPrivileges = true;
                    PrivateDevices = true;
                    PrivateTmp = true;
                    ProtectHome = true;
                    ProtectSystem = "strict";
                  };
                };
                opentelemetry-collector-langfuse-auth = {
                  description = "Render Langfuse Basic Auth header for OpenTelemetry Collector";
                  before = [ "opentelemetry-collector.service" ];
                  requiredBy = [ "opentelemetry-collector.service" ];
                  serviceConfig = {
                    Type = "oneshot";
                    RemainAfterExit = true;
                    UMask = "0077";
                    RuntimeDirectory = "opentelemetry-collector-langfuse-auth";
                    RuntimeDirectoryMode = "0700";
                    EnvironmentFile = config.sops.secrets."opencode-langfuse-env".path;
                  };
                  script = ''
                    set -eu
                    auth="$(printf '%s:%s' "$LANGFUSE_PUBLIC_KEY" "$LANGFUSE_SECRET_KEY" | ${pkgs.coreutils}/bin/base64 -w0)"
                    printf 'LANGFUSE_OTEL_AUTH=%s\n' "$auth" > /run/opentelemetry-collector-langfuse-auth/auth.env
                    chmod 0400 /run/opentelemetry-collector-langfuse-auth/auth.env
                  '';
                };
                opentelemetry-collector = {
                  after = [
                    "opentelemetry-collector-langfuse-auth.service"
                    "docker-langfuse-web.service"
                  ];
                  requires = [ "opentelemetry-collector-langfuse-auth.service" ];
                  serviceConfig.EnvironmentFile = "/run/opentelemetry-collector-langfuse-auth/auth.env";
                };
              };

            timers = {
              langfuse-memory-scores = {
                wantedBy = [ "timers.target" ];
                timerConfig = {
                  OnCalendar = "hourly";
                  Persistent = true;
                };
              };
              langfuse-mode-radar = {
                wantedBy = [ "timers.target" ];
                timerConfig = {
                  OnCalendar = "*-*-* 00:30:00";
                  Persistent = false;
                };
              };
            };
          };

          virtualisation.oci-containers.containers =
            let
              s3 =
                prefix: extra:
                lib.mapAttrs' (key: lib.nameValuePair "LANGFUSE_S3_${prefix}_${key}") (
                  {
                    BUCKET = "langfuse";
                    REGION = "auto";
                    ENDPOINT = "http://minio:9000";
                    ACCESS_KEY_ID = "minio";
                    FORCE_PATH_STYLE = "true";
                  }
                  // extra
                );
              commonEnv = {
                LANGFUSE_LLM_CONNECTION_WHITELISTED_HOST = "host.docker.internal";
                LANGFUSE_LLM_CONNECTION_WHITELISTED_IPS = "172.18.0.1,172.17.0.1,${config.codyos.site.hosts.nas.lan}";

                NEXTAUTH_URL = "https://langfuse.${domain}";
                CLICKHOUSE_MIGRATION_URL = "clickhouse://clickhouse:9000";
                CLICKHOUSE_URL = "http://clickhouse:8123";
                CLICKHOUSE_USER = "clickhouse";
                CLICKHOUSE_CLUSTER_ENABLED = "false";
                REDIS_HOST = "redis";
              }
              // s3 "EVENT_UPLOAD" { PREFIX = "events/"; }
              // s3 "MEDIA_UPLOAD" {
                PREFIX = "media/";
                ENDPOINT = "https://minio.${domain}";
                INTERNAL_ENDPOINT = "http://minio:9000";
              }
              // s3 "BATCH_EXPORT" {
                PREFIX = "exports/";
                EXTERNAL_ENDPOINT = "http://127.0.0.1:9090";
              };
              app = {
                environment = commonEnv;
                dependsOn = [
                  "postgres"
                  "redis"
                  "minio"
                  "clickhouse"
                ];
                extraOptions = [ "--add-host=host.docker.internal:host-gateway" ];
              };
            in
            lib.mapAttrs
              (
                name: container:
                container
                // {
                  environmentFiles = [ config.sops.secrets."langfuse-env".path ];
                  networks = [ "langfuse" ];
                  extraOptions = [ "--network-alias=${name}" ] ++ container.extraOptions or [ ];
                }
              )
              {
                langfuse-web = app // {
                  image = "docker.langfuse.com/langfuse/langfuse:4.101.0@sha256:4992628a2ba61e49224819c66a7de2aac7a0c7255ee51e1023ee492480ca0a47";
                  ports = [ "127.0.0.1:3030:3000" ];
                };
                langfuse-worker = app // {
                  image = "docker.langfuse.com/langfuse/langfuse-worker:4.101.0@sha256:870d9eda1a14f7667a13c2078a966a5968e932ac156f23651737d488a7729a85";
                };
                postgres = {
                  image = "docker.io/postgres:17@sha256:1b1eb5b6a5814539681da4115da7c68dba070af277f94e0a771b05d3b2ff4b3a";
                  environment = {
                    TZ = "UTC";
                    PGTZ = "UTC";
                  };
                  volumes = [ "/mnt/appdata/langfuse/postgres:/var/lib/postgresql/data" ];
                };
                clickhouse = {
                  image = "docker.io/clickhouse/clickhouse-server:26.3@sha256:3ac485974445bce0c173af84e4b32b8b5d86ba8c7f20daa0ded1ecd44184b8d8";
                  user = "101:101";
                  environment.CLICKHOUSE_USER = "clickhouse";
                  volumes = [
                    "/mnt/appdata/langfuse/clickhouse:/var/lib/clickhouse"
                    "/mnt/appdata/langfuse/clickhouse-logs:/var/log/clickhouse-server"
                  ];
                };
                minio = {
                  image = "cgr.dev/chainguard/minio:latest@sha256:d55f7d1f66811a6c43e045dcbda56809e1d7517af3e873db801970799a4a30b1";
                  entrypoint = "sh";
                  cmd = [
                    "-c"
                    ''
                      minio server --address :9000 --console-address :9001 /data &
                      server_pid=$!
                      until mc alias set local http://127.0.0.1:9000 "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"; do sleep 1; done
                      mc mb --ignore-existing local/langfuse
                      wait "$server_pid"
                    ''
                  ];
                  ports = [ "127.0.0.1:${toString minioPort}:9000" ];
                  volumes = [ "/mnt/appdata/langfuse/minio:/data" ];
                };
                redis = {
                  image = "docker.io/redis:7@sha256:19f8c410eb398a34e767a57c9fd37cb9fb6e8c7b34439db8e8b856d861c10669";
                  entrypoint = "sh";
                  cmd = [
                    "-c"
                    "exec redis-server --requirepass \"$REDIS_AUTH\" --maxmemory-policy noeviction"
                  ];
                  volumes = [ "/mnt/appdata/langfuse/redis:/data" ];
                };
              };

          services = {
            laya.classifiers = inputs.cognitive-assistant.lib.layaClassifiers;

            nginx.virtualHosts = lib.mkMerge [
              (mkNginxVhost {
                host = "langfuse.${domain}";
                port = 3030;
                proxyWebsockets = true;
                locationExtraConfig = ''
                  client_max_body_size 256m;
                  proxy_buffering off;
                '';
              })
              (mkNginxVhost {
                host = "minio.${domain}";
                port = minioPort;
                locationExtraConfig = ''
                  allow 127.0.0.1;
                  allow ${lan.subnet};
                  allow 100.64.0.0/10;
                  deny all;
                  client_max_body_size 1g;
                  proxy_request_buffering off;
                  proxy_buffering off;
                '';
              })
              {
                "langfuse.${domain}".locations."= /api/public/otel/v1/traces" = {
                  proxyPass = "http://127.0.0.1:4318/api/public/otel/v1/traces";
                  extraConfig = ''
                    allow 127.0.0.1;
                    allow ${lan.subnet};
                    allow 100.64.0.0/10;
                    deny all;
                    client_max_body_size 256m;
                    proxy_buffering off;
                  '';
                };
              }
            ];
          };

          networking.firewall.interfaces.${bridge}.allowedTCPPorts = [ endpoint.port ];
        };
    };

    hermes-cody.nixos =
      {
        config,
        inputs,
        pkgs,
        ...
      }:
      let
        cfg = config.services.hermes-agent;
        pyPkgs = cfg.package.python.pkgs;
        sdk = import ../harness/_sdk.nix;
        publishedLangfuseManifest = "${config.codyos.site.user.home}/.cache/cognitive-assistant/langfuse-versions.json";
        langfuseManifest = "/run/hermes-langfuse-versions/langfuse-versions.json";
        langfuse = pkgs.runCommand "langfuse" { } ''
          cp -R ${
            pkgs.fetchFromGitHub {
              owner = "NousResearch";
              repo = "hermes-official-plugins";
              rev = "a4e311e433f1470b1fec15434deea6a05e8644eb";
              hash = "sha256-q9gpwik7FUp2z6H69z5eoq7qNZYvdi6KvU7fOG796C4=";
            }
          }/langfuse "$out"
          chmod -R u+w "$out"
          ${pkgs.python3}/bin/python ${inputs.cognitive-assistant}/langfuse/patch-hermes.py "$out"
        '';
        langfuse415 = pyPkgs.buildPythonPackage {
          inherit (sdk) pname version format;
          src = sdk.src pkgs.fetchPypi;
          dependencies = [ pyPkgs.backoff ];
          dontCheckRuntimeDeps = true;
          pythonImportsCheck = [ ];
        };
      in
      {
        codyos.hermes-agent.extraPythonPackages = [ langfuse415 ];

        services.hermes-agent = {
          extraPlugins = [ langfuse ];
          environment = {
            HERMES_LANGFUSE_BASE_URL = "https://langfuse.${config.codyos.site.domain}";
            HERMES_LANGFUSE_VERSIONS_FILE = langfuseManifest;
          };
        };

        systemd = {
          services.hermes-langfuse-versions = {
            description = "Share published Langfuse versions with Hermes";
            before = [ "hermes-agent.service" ];
            wantedBy = [ "multi-user.target" ];
            path = [ pkgs.coreutils ];
            serviceConfig = {
              Type = "oneshot";
              User = config.codyos.site.user.name;
              Group = cfg.group;
              RuntimeDirectory = "hermes-langfuse-versions";
              RuntimeDirectoryMode = "0750";
              RuntimeDirectoryPreserve = "yes";
            };
            script = ''
              if [ -r "${publishedLangfuseManifest}" ]; then
                install -m 0440 "${publishedLangfuseManifest}" "${langfuseManifest}.new"
                mv -f "${langfuseManifest}.new" "${langfuseManifest}"
              else
                rm -f "${langfuseManifest}"
              fi
            '';
          };
          paths.hermes-langfuse-versions = {
            description = "Watch the published Langfuse version manifest";
            wantedBy = [ "multi-user.target" ];
            pathConfig.PathChanged = publishedLangfuseManifest;
          };
        };
      };
  };
}
