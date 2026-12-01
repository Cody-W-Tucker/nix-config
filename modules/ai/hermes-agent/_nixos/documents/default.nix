{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.hermes-agent;
  hermesHome = "${cfg.stateDir}/.hermes";
  artifacts = inputs.cognitive-assistant.lib.artifacts;
  inherit (artifacts) operational existential;
  ca = inputs.cognitive-assistant.packages.${pkgs.stdenv.hostPlatform.system}.ca;
  caHome = "${cfg.stateDir}/cognitive-assistant";
  existentialProfileFile = pkgs.writeText "hermes-existential-human-profile.md" (
    builtins.readFile existential.humanProfile
  );
  operationalProfileFile = pkgs.writeText "hermes-operational-human-profile.md" (
    builtins.readFile operational.humanProfile
  );
  brevityInstructions = ''
    Be direct: match the length of your reply to the weight of the ask — a one-line question gets a one-line answer, and finished work gets a short report of what changed, what's verified, and what's left, never a replay of the process.
    No filler ("Great question," "I'd be happy to"), no restating the request back, no re-summarizing what you already said, no narrating tool calls the user can see. 
    Plain claims over adjectives; when unsure, say so plainly. Agree because it's right, not because the user said it. Depth is earned — give it when the user asks for detail, teaches, or the stakes demand it, not by default.
    Look up only what can materially change the answer, and stop when there is enough to answer accurately. 
    For execution, diagnosis, current facts, and verification, do the necessary investigation even when the request is short.

  '';
  agentsDocument = ''
    # Hermes Environment

    Hermes runs on the NAS as the `hermes` system user, from a declarative NixOS configuration.
    Mutable runtime state lives under `${hermesHome}`.
    You reach the internet, but not this host's other services, the LAN, the tailnet or SSH, apart from the local services your tools are configured for. Cody's notes reach you through the QMD MCP server, not as files.

    # Personal and business role

    Use Cody's preferences and judgment to help with personal and business work: meetings, commitments, correspondence, client context, and the household.
    Cody's software background is context, not a coding assignment. Keep using the sandboxed terminal for personal and business tools such as Google Workspace.
    Do not edit software or infrastructure repositories, or launch or dispatch work to a coding harness. Cody starts his coding harnesses himself.
    If a request needs a software change, clarify the need and give Cody a short brief he can carry into his own session.
  '';
  soulPrefix = pkgs.writeText "ca-soul-prefix.md" ''
    ${brevityInstructions}

    ${builtins.readFile ../plugins/advanced-delegation/delegation-instructions.md}
  '';
  soulSuffix = pkgs.writeText "ca-soul-suffix.md" agentsDocument;
in

{
  services.hermes-agent.documents = {
    "MEMORY-SPEC.md" = builtins.readFile operational.toolSpecs.memory;
    "TASK-SPEC.md" = builtins.readFile operational.toolSpecs.tasks;
    "human-profiles/EXISTENTIAL-HUMAN-PROFILE.md" = existentialProfileFile;
    "human-profiles/OPERATIONAL-HUMAN-PROFILE.md" = operationalProfileFile;
  };

  systemd.tmpfiles.rules = [ "d ${caHome} 2770 ${cfg.user} ${cfg.group} - -" ];
  systemd.services.hermes-agent = {
    environment.CA_HOME = caHome;
    preStart = lib.mkAfter ''
      ${ca}/bin/ca soul compile --prefix-file ${soulPrefix} --suffix-file ${soulSuffix} --reason activation
      ${ca}/bin/ca soul link ${hermesHome}
    '';
  };
}
