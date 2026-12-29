{ pkgs, ... }: {
  # Enable the X11 windowing system.
  # services.xserver.enable = true;
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      nvidia-vaapi-driver
      intel-media-driver
      libva-vdpau-driver
      libvdpau
      vulkan-loader
    ];
    extraPackages32 = with pkgs; [
      vulkan-loader
      gst_all_1.gst-libav
    ];
  };

  hardware.nvidia.open = true;

  hardware.nvidia.powerManagement.enable = true;
  # Optional but recommended for newer drivers:
  hardware.nvidia.powerManagement.finegrained = false;

  # programs.tuxclocker = {
  # enable = true;
  # useUnfree = true;
  # enabledNVIDIADevices = [0];
  # };

  environment.systemPackages = with pkgs; [
    nvtopPackages.full
    displaycal
    argyllcms
  ];
  # NixOS's udev rule check also matches the commented-out `usb_id` and
  # `usb-db` program calls, so ship the rules without comments
  services.udev.packages = [
    (pkgs.runCommand "argyllcms-udev-rules" { } ''
      mkdir -p $out/lib/udev/rules.d
      grep -v '^#' ${pkgs.argyllcms}/etc/udev/rules.d/55-Argyll.rules \
        > $out/lib/udev/rules.d/55-Argyll.rules
    '')
  ];
}
