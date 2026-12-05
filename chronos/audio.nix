{pkgs, ...}: let
  sample_rate_cfg = {
    "context.properties" = {
      "default.clock.rate" = 48000;
      "default.clock.allowed-rates" = [44100 48000 88200 96000 176400 192000];
    };
  };
in {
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
  environment.systemPackages = with pkgs; [easyeffects qpwgraph];
}
