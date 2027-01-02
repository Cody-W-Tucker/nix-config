{ den, inputs, ... }:
{
  den.aspects = {
    media.server = {
      meta.need = {
        name = "watch";
        experience = "My movies, shows, music and books sit in one library I reach from any device.";
        partOf = null;
      };
      includes = [ den.aspects.media-library ];
    };

    media-downloads.includes = [ den.aspects.media-library ];

    media-library.nixos = {
      imports = [ inputs.vpn-confinement.nixosModules.default ];

      users.groups.media.gid = 983;

      systemd.tmpfiles.rules = [
        "d /mnt/media 0755 root root - -"
        "d /mnt/media/AudioBookShelf 2775 root media - -"
        "d /mnt/media/Books 2775 root media - -"
        "d /mnt/media/Channels 2775 root media - -"
        "d /mnt/media/Downloads 2775 root media - -"
        "d /mnt/media/Downloads/incomplete 2775 root media - -"
        "d /mnt/media/Downloads/books 2775 root media - -"
        "d /mnt/media/Movies 2775 root media - -"
        "d /mnt/media/Music 2775 root media - -"
        "d /mnt/media/TV\\x20Shows 2775 root media - -"
      ];
    };
  };
}
