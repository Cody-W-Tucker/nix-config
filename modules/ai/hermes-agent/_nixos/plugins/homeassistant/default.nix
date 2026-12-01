{
  config,
  lib,
  pkgs,
  ...
}:
let
  homeAssistantPlugin = import ../lib/build-plugin.nix pkgs {
    name = "homeassistant";
    rev = "de573b2d884606d8e00895e3ce347a6e52e38959";
    hash = "sha256-6/5LYUVT/cwGKF3+zvrTkb9nbpMHgdUQ5vyREgm5w2w=";
    requiresHermes = "0.21.5";
  };
in
{
  systemd.services.hermes-agent.preStart = ''
    ln -sfn ${homeAssistantPlugin} ${config.services.hermes-agent.stateDir}/.hermes/plugins/homeassistant
  '';
  codyos.hermes-agent.egress.loopbackPorts = [ 8123 ];
  services.hermes-agent = {
    extraPlugins = lib.mkOrder 900 [ homeAssistantPlugin ];
    environment.HASS_URL = "http://127.0.0.1:8123";
  };
}
