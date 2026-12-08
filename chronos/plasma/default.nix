{
  pkgs,
  flakePkgs,
  ...
}: {
  services.desktopManager.plasma6.enable = true;
  services.displayManager.plasma-login-manager.enable = true;

  environment.variables.NIXOS_OZONE_WL = "1"; # run Electron/Chromium apps natively on Wayland

  systemd.targets.sleep.enable = false;
  systemd.targets.suspend.enable = false;
  systemd.targets.hibernate.enable = false;
  systemd.targets.hybrid-sleep.enable = false;

  environment.systemPackages = [flakePkgs.apple-cursor-theme];
}
