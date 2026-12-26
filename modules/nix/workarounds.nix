{ den, inputs, ... }:
let
  today = inputs.self.lastModifiedDate;
in
{
  den.default.includes = [ den.aspects.workarounds ];

  den.aspects.workarounds = {
    nixos = {
      imports = [ inputs.playbook.nixosModules.workarounds ];
      playbook = { inherit today; };
    };

    provides.to-users.homeManager = {
      imports = [ inputs.playbook.homeManagerModules.workarounds ];
      playbook = { inherit today; };
    };
  };
}
