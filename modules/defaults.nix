{
  den.default.nixos = {
    time.timeZone = "America/Chicago";

    users = {
      mutableUsers = false;
      groups.media = { };
      groups.documents = { };
    };

    security.pki.caCertificateBlacklist = [
      "Comodo AAA Services root"
    ];
  };
}
