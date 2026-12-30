{
  den.aspects.harness.provides.to-users.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.codyos.harness) skills;
      mkAgentsSkill =
        name: content:
        if lib.hm.strings.isPathLike content then
          lib.nameValuePair ".agents/skills/${name}" {
            source = pkgs.runCommandLocal "agents-skill-${lib.strings.sanitizeDerivationName name}" { } ''
              source=${lib.escapeShellArg "${content}"}
              if [[ -d "$source" ]]; then
                ln -s "$source" "$out"
              else
                mkdir -p "$out"
                ln -s "$source" "$out/SKILL.md"
              fi
            '';
          }
        else
          lib.nameValuePair ".agents/skills/${name}/SKILL.md" { text = content; };
    in
    {
      options.codyos.harness.skills = lib.mkOption {
        type = lib.types.attrsOf (lib.types.either lib.types.lines lib.types.path);
        default = { };
        description = ''
          Agent Skills shared by every harness. The attribute name is the skill
          directory; the value is SKILL.md text, a SKILL.md path, or a skill
          directory.
        '';
      };

      config = {
        codyos.harness.skills = removeAttrs config.programs.playbook.skills [ "playbook-ship" ];

        programs.claude-code.skills = skills;
        home.file = lib.mapAttrs' mkAgentsSkill skills;
      };
    };
}
