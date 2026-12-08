{
  pkgs,
  lib,
  ...
}: {
  # Installed alongside GNOME so either session can be picked from GDM
  services.desktopManager.plasma6.enable = true;

  # Both GNOME and Plasma provide an SSH askpass helper
  programs.ssh.askPassword = lib.mkForce "${pkgs.kdePackages.ksshaskpass}/bin/ksshaskpass";
}
