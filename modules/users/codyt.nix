{ den, inputs, ... }:
{
  den.aspects.codyt = {
    includes = [
      den.batteries.primary-user
      (den.batteries.user-shell "zsh")
    ];

    user = {
      description = "Cody Tucker";
      extraGroups = [
        "media"
        "scanner"
        "lp"
        "input"
        "documents"
      ];
      openssh = {
        authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPXIeaKoUyJ4PfoNUyXEibkFqCKlfT3VLZAR1RfDanNA termius-phone"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJkUAtqd1GcKYejbmpxjLzXdMoDojpVuNXEEBhYQjVgY cody@tmvsocial.com"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDS8SglSxSwTUYWOk5takqfqS8HYWhXT2y/AhqtplkAp codyt@nas"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKXcYl6nQLbCQmFihH3DHXFAmmmS5CxcLpYKnSl7EL7b herdr-mobile"
        ];
      };
    };

    provides.to-hosts.nixos =
      { config, ... }:
      {
        sops.secrets."codyt-password".neededForUsers = true;
        users.users.codyt.hashedPasswordFile = config.sops.secrets."codyt-password".path;
      };

    homeManager =
      { config, ... }:
      {
        sops = {
          defaultSopsFile = inputs.nixos-secrets + "/secrets/secrets.yaml";
          age.sshKeyPaths = [ "${config.home.homeDirectory}/.ssh/id_ed25519" ];
          gnupg.sshKeyPaths = [ ];
        };
      };
  };
}
