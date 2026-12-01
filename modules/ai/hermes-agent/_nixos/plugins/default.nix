{ ... }:
{
  services.hermes-agent.settings.plugins.enabled = [
    "langfuse"
    "homeassistant"
    "advanced-delegation"
    "bubblewrap"
    "memory-wiki"
    "agenda"
    "engagements"
    "google-meet"
  ];

  imports = [
    ./langfuse
    ./hindsight
    ./homeassistant
    ./advanced-delegation
    ./bubblewrap
    ./memory-wiki
    ./claude-subscription-directsdk
    ./personal.nix
    ./google-meet
  ];
}
