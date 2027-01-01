{ den, ... }:
{
  den.aspects.nightly-repair = {
    meta.need = {
      experience = "An agent fixes overnight build conflicts and the NAS retries the repaired update without waiting for another night.";
      partOf = "nightly-build";
      servedBy = [ "services.kintsugi" ];
    };
    includes = [ den.aspects.escalate ];

    nixos = {
      codyos.escalate.handledUnits = [
        "nightly-build[.]service"
        "nixos-upgrade[.]service"
        "kintsugi-package-conflict-retry[.]service"
      ];

      services.kintsugi.protocols.package-conflict = {
        approved = "3e8f1da8b9c3";
        need = "nightly-build";
        units = [
          "nightly-build"
          "nixos-upgrade"
        ];
        repository = "/etc/nixos";
        instructions = "Fix the build through Kata and verify both hosts in the pipeline.";
      };
    };
  };
}
