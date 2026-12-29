{
  lib,
  pkgs,
  systemName,
  ...
}:
{
  networking.hostName = systemName; # Define your hostname.
  networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.
  networking.wireless.enable = lib.mkForce false; # NetworkManager enables wpa_supplicant, but there is no Wi-Fi hardware
  networking.hostId = "d2ba5a8d";

  # Static address so the router's UDP 41641 port forward for tailscale stays valid
  networking.networkmanager.ensureProfiles.profiles.lan = {
    connection = {
      id = "lan";
      type = "ethernet";
      interface-name = "enp0s31f6";
      autoconnect-priority = 100;
    };
    ipv4 = {
      method = "manual";
      address1 = "10.0.0.10/16,10.0.0.1";
      dns = "10.0.0.1;";
    };
    ipv6.method = "auto";
  };

  services.openssh.enable = true;
  services.tailscale.enable = true;

  # services.fail2ban = {
  # enable = true;
  # maxretry = 5;
  # ignoreIP = [
  # "100.64.0.0/10" # tailscale IP range
  # "192.168.0.0/16" # LAN IP range
  # ];
  # };

  environment.systemPackages = with pkgs; [ tailscale ];

  networking.hostFiles = [ /secrets/seedbox_host ];

  boot.kernel.sysctl = {
    "net.ipv4.conf.all.forwarding" = true;
    "net.ipv6.conf.all.forwarding" = true;
  };

  networking.firewall.enable = false;
  # networking.firewall.allowedUDPPorts = [41641 9354];
  networking.firewall.checkReversePath = "loose";
  # networking.firewall.trustedInterfaces = ["tailscale0" "docker0" "veth823d546"];
}
