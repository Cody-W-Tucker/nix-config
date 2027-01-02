{ den, inputs, ... }:
let
  socket = "/run/interview-mcp.sock";
  builtInCodingSessions = [
    "persona_adjustment"
    "persona_blind"
    "persona_compile"
    "persona_draft"
    "persona_finish"
    "persona_override"
    "persona_publish"
  ];
in
{
  den.aspects = {
    coding-agents.includes = [ den.aspects.interview ];
    hermes-cody.includes = [ den.aspects.interview.hermes ];

    interview = {
      provides.to-users.homeManager =
        { pkgs, ... }:
        {
          programs.opencode.settings = {
            inherit
              (inputs.cognitive-assistant.lib.interviewOpenCode {
                inherit (pkgs.stdenv.hostPlatform) system;
                consumers = [ "project" ];
              })
              plugins
              skills
              ;
          };
        };

      hermes = {
        meta.need = {
          experience = "Hermes interviews me about how I work and about goals that span projects, and what I say adds to the same persona my coding sessions build from.";
          partOf = "agents";
          servedBy = [ "systemd.services.interview-mcp@" ];
        };

        nixos =
          {
            config,
            lib,
            pkgs,
            ...
          }:
          let
            owner = config.codyos.site.user;
            inherit (inputs.cognitive-assistant.packages.${pkgs.stdenv.hostPlatform.system}) interview;
          in
          {
            environment.etc."hermes/skills/interview".source = pkgs.linkFarm "hermes-interview-skills" (
              lib.genAttrs [
                "interview"
                "persona-interview"
                "project-interview"
              ] (name: "${inputs.cognitive-assistant}/.agents/skills/${name}")
            );

            services.hermes-agent.mcpServers.interview = {
              command = lib.getExe pkgs.socat;
              args = [
                "STDIO"
                "UNIX-CONNECT:${socket}"
              ];
            };

            systemd = {
              sockets.interview-mcp = {
                description = "Cody's interviews, for Hermes";
                wantedBy = [ "sockets.target" ];
                listenStreams = [ socket ];
                socketConfig = {
                  Accept = true;
                  SocketUser = config.services.hermes-agent.user;
                  SocketMode = "0600";
                };
              };

              services."interview-mcp@" = {
                description = "Cody's interviews, for Hermes";
                environment.CA_INTERVIEW_CONSUMERS = "persona";
                serviceConfig = {
                  User = owner.name;
                  WorkingDirectory = "${owner.home}/Projects/prompts";
                  ExecStart = "${lib.getExe interview} mcp --without ${lib.concatStringsSep "," builtInCodingSessions}";
                  StandardInput = "socket";
                  StandardOutput = "socket";
                  StandardError = "journal";
                  NoNewPrivileges = true;
                  ProtectSystem = "strict";
                  ReadWritePaths = [ "${owner.home}/.local/share/cognitive-assistant" ];
                };
              };
            };
          };
      };
    };
  };
}
