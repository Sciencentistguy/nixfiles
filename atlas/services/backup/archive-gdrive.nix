{ pkgs, ... }:
let
  repo = "/storage-pool/borg/archive";
in
{
  systemd.timers."archive-gdrive-sync" = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "Sun 04:00";
      Persistent = true;
      RandomizedDelaySec = "1h";
    };
  };

  # Off-site copy of the borg `archive` repo on Google Drive. The repository is
  # checked first so that a corrupt repo is never synced over the good copy.
  systemd.services."archive-gdrive-sync" = {
    path = [
      pkgs.borgbackup
      pkgs.rclone
    ];
    environment.HOME = "/storage-pool/borg";
    script = ''
      borg check --repository-only ${repo}
      borg with-lock ${repo} \
        rclone sync --transfers=16 --checkers=16 \
          --stats 5m --stats-one-line --stats-log-level NOTICE \
          ${repo} borg:archive
    '';
    serviceConfig = {
      Type = "oneshot";
      User = "borg";
      Group = "borg";
      Nice = 19;
      IOSchedulingClass = "idle";
    };
  };
}
