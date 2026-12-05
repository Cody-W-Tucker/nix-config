{
  services.hermes-agent = {
    backend.mode = "none";
    settings.webapp = {
      enabled = true;
      host = "0.0.0.0";
      port = 9119;
    };
  };
}
