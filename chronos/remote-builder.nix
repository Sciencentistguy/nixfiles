let
  # LAN address: on the tailnet, Tailscale SSH answers instead of sshd and its
  # policy rejects nix-ssh
  hercules = "10.0.253.100";
in
{
  nix.distributedBuilds = true;
  nix.settings.builders-use-substitutes = true;

  nix.buildMachines = [
    {
      hostName = hercules;
      protocol = "ssh-ng";
      sshUser = "nix-ssh";
      # Authorised in hercules/nix-builder.nix
      sshKey = "/etc/ssh/ssh_host_ed25519_key";
      # base64 of hercules' /etc/ssh/ssh_host_ed25519_key.pub
      publicHostKey = "c3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSUFDVC9SWm1EMkJkSHJ6RUd5SGt1Z1pPZEtMQlNncUtGelM1MGZuYU80STUgcm9vdEBoZXJjdWxlcw==";
      systems = [
        "x86_64-linux"
        "i686-linux"
      ];
      maxJobs = 2;
      # No KVM in the container, so NixOS tests stay local
      supportedFeatures = [
        "big-parallel"
        "benchmark"
      ];
    }
  ];

  # Fall back to building locally promptly when hercules is down
  programs.ssh.extraConfig = ''
    Host ${hercules}
      ConnectTimeout 5
  '';
}
