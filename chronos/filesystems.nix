{ pkgs, ... }: {
  # Real disks
  fileSystems = {
    "/hdd" = {
      device = "/dev/disk/by-uuid/5e7178bf-d45a-4b45-8a07-2099cafd4ea6";
      fsType = "btrfs";
    };
    "/windows/c" = {
      device = "/dev/disk/by-uuid/9EAEDCB0AEDC81E7";
      fsType = "ntfs";
      options = [
        "noauto"
        "x-systemd.automount"
        "uid=jamie"
        "gid=users"
        "allow_other"
        "nofail"
        "x-systemd.device-timeout=15s"
      ];
      noCheck = true;
    };
    "/windows/d" = {
      device = "/dev/disk/by-uuid/149247C59247AA56";
      fsType = "ntfs";
      options = [
        "noauto"
        "x-systemd.automount"
        "uid=jamie"
        "gid=users"
        "allow_other"
        "nofail"
        "x-systemd.device-timeout=15s"
      ];
      noCheck = true;
    };
    "/atlas" = {
      fsType = "fuse";
      device = "${pkgs.sshfs-fuse}/bin/sshfs#jamie@100.88.57.38:/";
      options = [
        "noauto"
        "x-systemd.automount"
        "uid=jamie"
        "gid=users"
        "allow_other"
        "nofail"
        "x-systemd.device-timeout=15s"
      ];
    };
    # nfs
    "/ingest" = {
      device = "shiva.axolotl-shark.ts.net:/storage/ingest";
      fsType = "nfs";
      options = [
        "noauto"
        "x-systemd.automount"
        "nofail"
        "x-systemd.device-timeout=15s"
        "x-systemd.before=remote-fs.target"
        "x-systemd.after=tailscaled.service"
      ];
    };
    "/photos" = {
      device = "shiva.axolotl-shark.ts.net:/storage/photos";
      fsType = "nfs";
      options = [
        "noauto"
        "x-systemd.automount"
        "nofail"
        "x-systemd.device-timeout=15s"
        "x-systemd.before=remote-fs.target"
        "x-systemd.after=tailscaled.service"
      ];
    };
    "/media" = {
      device = "shiva.axolotl-shark.ts.net:/storage/media";
      fsType = "nfs";
      options = [
        "noauto"
        "x-systemd.automount"
        "nofail"
        "x-systemd.device-timeout=15s"
        "x-systemd.before=remote-fs.target"
        "x-systemd.after=tailscaled.service"
      ];
    };
    "/data" = {
      device = "shiva.axolotl-shark.ts.net:/storage/data";
      fsType = "nfs";
      options = [
        "noauto"
        "x-systemd.automount"
        "nofail"
        "x-systemd.device-timeout=15s"
        "x-systemd.before=remote-fs.target"
        "x-systemd.after=tailscaled.service"
      ];
    };
    # "/nix/var/nix/builds" = {
    #   device = "tmpfs";
    #   fsType = "tmpfs";
    #   options = [
    #     "mode=700"
    #   ];
    # };
  };

  # Stop user sessions before the network filesystems (and tailscale they rely on) go away,
  # otherwise processes with open NFS files hang in I/O until SIGKILL on shutdown.
  systemd.services."user@" = {
    after = [
      "remote-fs.target"
      "tailscaled.service"
    ];
    overrideStrategy = "asDropin";
  };

  boot.tmp.useTmpfs = true;
}
