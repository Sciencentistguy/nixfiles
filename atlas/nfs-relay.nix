# Forwards NFS from discordia on the LAN to shiva over tailscale, because
# tailscale on macOS is several times slower than on Linux. Used by
# discordia/filesystems.
{lib, ...}: let
  shiva = "100.97.174.99";

  # Everything else on the LAN is refused.
  allowedMacs = [
    "7e:86:85:80:b4:87" # discordia, private Wi-Fi address for this network
  ];
in {
  networking.nat = {
    enable = true;
    extraCommands =
      lib.concatMapStrings (mac: ''
        iptables -w -t nat -A nixos-nat-pre -i enp0s31f6 -d 10.0.0.10 -p tcp --dport 2049 -m mac --mac-source ${mac} -j DNAT --to-destination ${shiva}:2049
      '') allowedMacs
      # Only relayed connections, or any LAN device could reach shiva by routing through atlas.
      + ''
        iptables -w -t nat -A nixos-nat-post -o tailscale0 -d ${shiva} -p tcp --dport 2049 -m conntrack --ctstate DNAT -j MASQUERADE
      '';
  };
}
