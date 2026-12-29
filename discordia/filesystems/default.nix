{
  config,
  lib,
  ...
}:
let
  shares = [
    "ingest"
    "photos"
    "media"
  ];

  # autofs mounts from whichever of these responds, preferring the LAN. The
  # tailscale address must be an IP: given the hostname, autofs picks it first.
  servers = [
    "10.0.253.1"
    "100.97.174.99(1)"
  ];

  options = lib.concatStringsSep "," [
    "fstype=nfs"
    "vers=4"
    "port=2049" # skips a slow portmapper lookup on each server
    "rw"
    "resvport"
    "noowners"
    "intr"
    "deadtimeout=60"
    "rsize=1048576"
    "wsize=1048576"
  ];

  idleUnmountSeconds = 600;

  # autofs silently ignores mount points in /Volumes, so those are symlinks.
  mountRoot = "/System/Volumes/Data/mnt";
in
{
  environment.etc.auto_nfs.text = lib.concatMapStrings (share: ''
    ${mountRoot}/${share} -${options} ${
      lib.concatMapStringsSep " " (server: "${server}:/storage/${share}") servers
    }
  '') shares;

  environment.etc.auto_master = {
    text = ''
      +auto_master
      /home auto_home -nobrowse,hidefromfinder
      /Network/Servers -fstab
      /- -static
      /- auto_nfs
    '';
    # The stock file, which macOS updates can restore
    knownSha256Hashes = [ "b2aac03248e8f229c703561f5bb059f9be491e5db9f447692398d775a9fb12a5" ];
  };

  # The maps live in /nix, which is not mounted yet when macOS starts autofs.
  launchd.daemons.autofs-reload = {
    script = ''
      # ${config.environment.etc.auto_master.source} ${config.environment.etc.auto_nfs.source}
      /usr/sbin/automount -c -t ${toString idleUnmountSeconds}
      for share in ${toString shares}; do
        /bin/ln -sfn "${mountRoot}/$share" "/Volumes/$share"
      done
    '';
    serviceConfig.RunAtLoad = true;
  };
}
