{ pkgs, ... }: {
  hardware.rtl-sdr.enable = true; # udev rules + blacklists the DVB-T kernel driver
  users.users.jamie.extraGroups = [ "plugdev" ];
  environment.systemPackages = with pkgs; [
    sdrpp
    rtl-sdr
  ];
}
