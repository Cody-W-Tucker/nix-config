{ den, inputs, ... }:
let
  today = inputs.self.lastModifiedDate;
in
{
  den.aspects.workarounds = {
    nixos = {
      imports = [ inputs.dev-templates.nixosModules.workarounds ];
      playbook = { inherit today; };
    };
    provides.to-users.homeManager = {
      imports = [ inputs.dev-templates.homeManagerModules.workarounds ];
      playbook = { inherit today; };
    };
  };

  den.default.includes = [ den.aspects.workarounds ];
}
