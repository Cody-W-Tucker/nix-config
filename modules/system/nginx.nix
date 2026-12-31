{ den, ... }:
{
  den.default.includes = [ den.aspects.nginx ];
  den.aspects = {
    network.server.includes = [ den.aspects.nginx.server ];

    nginx = {
      nixos =
        { config, lib, ... }:
        {
          _module.args.mkNginxVhost =
            {
              host ? null,
              port ? null,
              service ? null,
              useACMEHost ? config.codyos.site.domain,
              forceSSL ? true,
              kTLS ? true,
              proxyHost ? "127.0.0.1",
              proxyWebsockets ? false,
              locationExtraConfig ? "",
              locations ? null,
              listen ? [ ],
              sso ? false,
              ssoBypass ? [ ],
              allowGrokbot ? false,
              default ? false,
            }:
            let
              resolvedHost = if service != null then "${service}.${useACMEHost}" else host;
              resolvedPort = if service != null then config.services.${service}.settings.server.port else port;
              hasCustomLocations = locations != null;
              proxyLocation = {
                proxyPass = "http://${proxyHost}:${toString resolvedPort}";
              }
              // lib.optionalAttrs proxyWebsockets { inherit proxyWebsockets; }
              // lib.optionalAttrs (locationExtraConfig != "") { extraConfig = locationExtraConfig; };
              appLocations = if hasCustomLocations then locations else { "/" = proxyLocation; };
              authelia = config.services.authelia.instances.main or null;
              autheliaAddress = lib.removeSuffix "/" (lib.removePrefix "tcp://" authelia.settings.server.address);
              ssoGuard = ''
                auth_request /internal/authelia/authz;
                auth_request_set $user $upstream_http_remote_user;
                auth_request_set $groups $upstream_http_remote_groups;
                auth_request_set $name $upstream_http_remote_name;
                auth_request_set $email $upstream_http_remote_email;
                proxy_set_header Remote-User $user;
                proxy_set_header Remote-Groups $groups;
                proxy_set_header Remote-Name $name;
                proxy_set_header Remote-Email $email;
                auth_request_set $redirection_url $upstream_http_location;
                error_page 401 =302 $redirection_url;
              '';
              ssoLocations =
                lib.mapAttrs (
                  _: location: location // { extraConfig = (location.extraConfig or "") + ssoGuard; }
                ) appLocations
                // lib.genAttrs ssoBypass (
                  _:
                  proxyLocation
                  // {
                    extraConfig = (proxyLocation.extraConfig or "") + ''
                      proxy_set_header Remote-User "";
                      proxy_set_header Remote-Groups "";
                      proxy_set_header Remote-Name "";
                      proxy_set_header Remote-Email "";
                    '';
                  }
                )
                // {
                  "/internal/authelia/authz" = {
                    proxyPass = "http://${autheliaAddress}/api/authz/auth-request";
                    recommendedProxySettings = false;
                    extraConfig = ''
                      internal;
                      proxy_set_header X-Original-Method $request_method;
                      proxy_set_header X-Original-URL $scheme://$host$request_uri;
                      proxy_set_header X-Forwarded-For $remote_addr;
                      proxy_set_header Content-Length "";
                      proxy_set_header Connection "";
                      proxy_pass_request_body off;
                      proxy_http_version 1.1;
                    '';
                  };
                };
              finalLocations = if sso then ssoLocations else appLocations;
            in
            assert lib.assertMsg (
              resolvedHost != null
            ) "mkNginxVhost: either `host` or `service` must be provided";
            assert lib.assertMsg (
              hasCustomLocations || resolvedPort != null
            ) "mkNginxVhost: either `locations` or `port`/`service` must be provided";
            assert lib.assertMsg (
              !sso || authelia != null
            ) "mkNginxVhost: `sso` needs the authelia aspect on this host";
            assert lib.assertMsg (
              ssoBypass == [ ] || (sso && !hasCustomLocations)
            ) "mkNginxVhost: `ssoBypass` needs `sso` and a `port`/`service` upstream";
            {
              ${resolvedHost} = {
                inherit
                  default
                  forceSSL
                  kTLS
                  useACMEHost
                  ;
                locations = finalLocations;
                extraConfig = lib.optionalString (!allowGrokbot) ''
                  if ($from_grokbot) {
                    return 403;
                  }
                '';
              }
              // lib.optionalAttrs (listen != [ ]) { inherit listen; };
            };
        };

      server.meta.need = {
        experience = "Every home app opens when I go to it by name, with a valid certificate, at home or over Tailscale.";
        partOf = null;
        alerts =
          let
            frontDoorDown = ''nginx_up == 0 or avg by (host) (probe_success{job="nginx-apps", through="nginx"}) < 0.5 or avg by (host) (up{job="nginx-apps"}) < 0.5'';
          in
          {
            front-door-down = {
              notifyOnly = true;
              expr = "max by (host) (clamp_max(${frontDoorDown}, 0))";
              for = "5m";
              summary = "Most home apps can't be opened. Nginx on {{ $labels.host }} is down, the app checker is down, or most apps have failed to open through it for 5 minutes.";
              runbook = "Check that Nginx runs, that app names resolve on the NAS and that the certificate is valid.";
            };

            app-not-opening = {
              notifyOnly = true;
              expr = ''min by (host, app) (probe_success{job="nginx-apps"}) == 0 unless on (host) (${frontDoorDown})'';
              for = "10m";
              summary = "{{ $labels.app }} doesn't open. It has returned a server error or no answer for 10 minutes.";
              runbook = ''Query probe_success{job="nginx-apps"} and probe_http_status_code for this app. through="nginx" opens its address, and through="direct" asks the app behind the login page.'';
            };
          };
      };

      server.nixos =
        {
          config,
          lib,
          mkNginxVhost,
          pkgs,
          ...
        }:
        let
          inherit (config.codyos.site) domain;
          inherit (config.codyos.site) grokbot;
          localHost = config.codyos.site.hosts.${config.networking.hostName};
          blackbox = config.services.prometheus.exporters.blackbox;
          checkAgent = "codyos-nginx-check";
          apps = lib.filterAttrs (
            name: _: name == domain || builtins.match "[a-z0-9-]+\\.${lib.escapeRegex domain}" name != null
          ) config.services.nginx.virtualHosts;
          # The login page answers for a guarded app even when the app is down.
          guardedApps = lib.filterAttrs (
            _: vhost:
            vhost.locations ? "/internal/authelia/authz"
            && builtins.match "http://[0-9.]+:[0-9]+" (toString vhost.locations."/".proxyPass) != null
          ) apps;
          appTarget = through: app: url: {
            targets = [ url ];
            labels = {
              inherit app through;
              host = config.networking.hostName;
            };
          };
        in
        {
          sops.secrets = {
            cloudflare-api-email = { };
            cloudflare-api-key = { };
          };

          users.users.nginx.extraGroups = [ "acme" ];

          security.acme = {
            acceptTerms = true;
            defaults = {
              inherit (config.codyos.site.user) email;
            };
            certs.${domain} = {
              extraDomainNames = [ "*.${domain}" ];
              dnsProvider = "cloudflare";
              dnsResolver = "1.1.1.1:53";
              credentialFiles = {
                "CF_API_EMAIL_FILE" = config.sops.secrets.cloudflare-api-email.path;
                "CLOUDFLARE_DNS_API_TOKEN_FILE" = config.sops.secrets.cloudflare-api-key.path;
              };
            };
          };

          services.nginx = {
            enable = true;
            package = pkgs.nginxMainline;
            recommendedTlsSettings = true;
            recommendedOptimisation = true;
            recommendedGzipSettings = true;
            recommendedProxySettings = true;
            appendHttpConfig = ''
              proxy_headers_hash_max_size 1024;
              proxy_headers_hash_bucket_size 128;
              map "$remote_addr:$http_user_agent" $is_visit {
                default 1;
                127.0.0.1:${checkAgent} 0;
                ::1:${checkAgent} 0;
                ${localHost.lan}:${checkAgent} 0;
                ${localHost.tailscale}:${checkAgent} 0;
              }
              access_log /var/log/nginx/access.log combined if=$is_visit;
              geo $from_grokbot {
                default 0;
                ${grokbot.tailscale} 1;
                ${grokbot.tailscaleIPv6} 1;
              }
            '';
            virtualHosts =
              mkNginxVhost {
                host = "localhost";
                forceSSL = false;
                kTLS = false;
                useACMEHost = null;
                listen = [
                  {
                    addr = "127.0.0.1";
                    port = 9114;
                  }
                ];
                locations."/nginx_status".extraConfig = ''
                  stub_status on;
                  allow 127.0.0.1;
                  deny all;
                '';
              }
              // mkNginxVhost {
                host = "_";
                default = true;
                locations."/".return = "302 https://${domain}/";
              };
          };

          services.prometheus = {
            exporters.blackbox = {
              enable = true;
              listenAddress = "127.0.0.1";
              port = 9116;
              configFile = (pkgs.formats.yaml { }).generate "blackbox.yml" {
                modules.app = {
                  prober = "http";
                  timeout = "10s";
                  http = {
                    valid_status_codes = lib.range 200 499;
                    follow_redirects = false;
                    preferred_ip_protocol = "ip4";
                    headers.User-Agent = checkAgent;
                  };
                };
              };
            };
            scrapeConfigs = [
              {
                job_name = "nginx-apps";
                metrics_path = "/probe";
                params.module = [ "app" ];
                scrape_interval = "1m";
                scrape_timeout = "15s";
                static_configs =
                  lib.mapAttrsToList (app: _: appTarget "nginx" app "https://${app}/") apps
                  ++ lib.mapAttrsToList (
                    app: vhost: appTarget "direct" app "${vhost.locations."/".proxyPass}/"
                  ) guardedApps;
                relabel_configs = [
                  {
                    source_labels = [ "__address__" ];
                    target_label = "__param_target";
                  }
                  {
                    source_labels = [ "__param_target" ];
                    target_label = "instance";
                  }
                  {
                    target_label = "__address__";
                    replacement = "127.0.0.1:${toString blackbox.port}";
                  }
                ];
              }
            ];
          };

          networking.firewall = {
            allowedTCPPorts = [
              80
              443
            ];
          };
        };
    };
  };
}
