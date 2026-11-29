{pkgs, ...}: let
  alertAddress = "jamie@quigley.xyz";
  onFailure = ["notify-email@%n.service"];
in {
  # Deliver straight to Google's MX, as shiva's postfix does
  programs.msmtp = {
    enable = true;
    setSendmail = true;
    accounts.default = {
      host = "aspmx.l.google.com";
      port = 25;
      tls = true;
      tls_starttls = true;
      auth = false;
      from = "root@atlas.local";
    };
  };

  systemd.services."notify-email@" = {
    description = "Send email notification for %i";
    scriptArgs = "%i";
    script = ''
      {
        printf 'To: ${alertAddress}\nSubject: SYSTEMD FAILURE (atlas): %s\n\n' "$1"
        ${pkgs.systemd}/bin/journalctl -u "$1" -n 50 --no-pager
      } | ${pkgs.msmtp}/bin/msmtp ${alertAddress}
    '';
    serviceConfig.Type = "oneshot";
  };

  systemd.services."archive-gdrive-sync".onFailure = onFailure;
  systemd.services."borgbackup-job-influxdb".onFailure = onFailure;
  systemd.services."zfs-scrub".onFailure = onFailure;

  services.zfs.autoScrub = {
    enable = true;
    interval = "monthly";
  };

  services.zfs.zed = {
    enableMail = true;
    settings = {
      ZED_EMAIL_ADDR = [alertAddress];
      ZED_EMAIL_PROG = "${pkgs.msmtp}/bin/msmtp";
      ZED_EMAIL_OPTS = "@ADDRESS@";
      ZED_NOTIFY_VERBOSE = false;
    };
  };
}
