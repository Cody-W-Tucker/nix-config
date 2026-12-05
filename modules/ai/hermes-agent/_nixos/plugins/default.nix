{ ... }:
{
  services.hermes-agent.settings.plugins.enabled = [
    "langfuse"
    "homeassistant"
    "advanced-delegation"
    "bubblewrap"
    "agenda"
    "google-meet"
  ];

  imports = [
    ./langfuse
    ./hindsight
    ./homeassistant
    ./advanced-delegation
    ./bubblewrap
    ./claude-subscription-directsdk
    ./personal.nix
    ./google-meet
  ];
}
