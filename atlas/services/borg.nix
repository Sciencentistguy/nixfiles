{pkgs, ...}: {
  services.borgbackup.jobs = {
    "influxdb" = {
      paths = "/storage-pool/services/influxdb";
      encryption = {
        mode = "none";
      };
      repo = "/storage-pool/backups/borg/influxdb";
      compression = "auto,zstd";
      environment.BORG_UNKNOWN_UNENCRYPTED_REPO_ACCESS_IS_OK = "yes";
      startAt = "daily";
    };
  };
}
