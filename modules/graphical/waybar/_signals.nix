let
  signal = {
    weather = 1;
    agenda = 2;
    tailscale = 3;
    remote-session = 4;
    update = 5;
    ai-usage = 13;
  };
in
{
  inherit signal;
  refresh = name: "pkill -RTMIN+${toString signal.${name}} waybar";
}
