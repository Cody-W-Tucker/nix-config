{
  den.aspects.hermes-cody.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      sharedFolders = [
        "/mnt/media"
        "/mnt/projects"
        "/mnt/knowledge"
      ];
      services = lib.concatStringsSep "\n" (
        lib.mapAttrsToList (
          name: { card, ... }: "- ${name}: ${card.description}, ${card.href}"
        ) config.codyos.homepage.cards
      );
    in
    {
      environment.etc."hermes/skills/homelab".source = pkgs.linkFarm "hermes-homelab-skills" {
        "tools/homelab" = pkgs.writeTextDir "SKILL.md" ''
          ---
          name: homelab
          description: The apps and services on Cody's home server, what each is for and its link.
          ---
          These run on the NAS, the machine you run on. When you have access to a
          service's API, its address and key are in your environment variables.
          Shared files are in ${lib.concatStringsSep ", " sharedFolders}.

          ${services}
        '';
      };

      systemd.services.hermes-agent.serviceConfig = {
        SupplementaryGroups = [
          "media"
          "users"
        ];
        ReadWritePaths = map (folder: "-${folder}") sharedFolders;
      };
    };
}
