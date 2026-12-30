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
        experience = "I open home apps by name with a valid certificate, at home or over Tailscale.";
        partOf = null;
      };

      server.nixos =
        {
          config,
          mkNginxVhost,
          pkgs,
          ...
        }:
        let
          inherit (config.codyos.site) domain;
          inherit (config.codyos.site) grokbot;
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
              access_log /var/log/nginx/access.log;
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
