{ pkgs, ... }:
let
  sample_rate_cfg = {
    "context.properties" = {
      "default.clock.rate" = 48000;
      "default.clock.allowed-rates" = [
        44100
        48000
        88200
        96000
        176400
        192000
      ];
    };
  };
in
{
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    wireplumber = {
      enable = true;
      extraScripts."restore-dsp-mode.lua" = builtins.readFile ./wireplumber/restore-dsp-mode.lua;
      extraConfig."90-restore-dsp-mode" = {
        "wireplumber.components" = [
          {
            name = "restore-dsp-mode.lua";
            type = "script/lua";
            provides = "custom.restore-dsp-mode";
          }
        ];
        "wireplumber.profiles".main."custom.restore-dsp-mode" = "required";
      };
    };
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    extraConfig.pipewire = {
      "98-sample-rates" = sample_rate_cfg;
    };
  };
  environment.systemPackages = with pkgs; [
    easyeffects
    qpwgraph
  ];

  # graphical-session.target can outlive a Plasma logout, so XDG autostart entries ordered on
  # it start alongside KWin on the next login and crash before its Wayland socket exists
  systemd.user.services.easyeffects = {
    description = "Easy Effects";
    wantedBy = [ "plasma-workspace.target" ];
    after = [ "plasma-workspace.target" ];
    partOf = [ "plasma-workspace.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.easyeffects}/bin/easyeffects --hide-window --service-mode";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };
  home-manager.users.jamie.xdg.configFile."autostart/com.github.wwmm.easyeffects.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Easy Effects
    Hidden=true
  '';
}
