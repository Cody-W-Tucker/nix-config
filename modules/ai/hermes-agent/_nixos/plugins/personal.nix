{ pkgs, ... }:
let
  buildPlugin = import ./lib/build-plugin.nix pkgs;
  agenda = buildPlugin {
    name = "agenda";
    owner = "zzzubair";
    repo = "hermes-agenda";
    subdir = ".";
    rev = "28d6eceea3622a24a4b910dcd02a183ff504a140";
    hash = "sha256-JhwXcWQx3+qNeAc/0+I+t+D/tz6JVwOLqh0wI2uMWY4=";
    requiresHermes = "0.23.0";
  };
in
{
  services.hermes-agent = {
    extraPlugins = [ agenda ];
    settings.plugins.entries.agenda.settings.reminders = "off";
  };
}
