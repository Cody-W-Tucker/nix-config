{ den, inputs, ... }:
let
  today = inputs.self.lastModifiedDate;
in
{
  den.default.includes = [ den.aspects.workarounds ];

  den.aspects.workarounds = {
    nixos = {
      imports = [ inputs.kiwari.nixosModules.workarounds ];
      kiwari = { inherit today; };
    };

    provides.to-users.homeManager = {
      imports = [ inputs.kiwari.homeManagerModules.workarounds ];
      kiwari = { inherit today; };
    };
  };
}
