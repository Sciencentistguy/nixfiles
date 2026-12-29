# Ships atlas's journal to Loki in the grafana container on shiva, with the same
# labels as shiva's Alloy (homelab repository, shiva/etc/alloy/config.alloy).
{ ... }: {
  services.alloy = {
    enable = true;
    extraFlags = [ "--disable-reporting" ];
  };

  environment.etc."alloy/config.alloy".text = ''
    loki.write "grafana" {
      endpoint {
        url = "http://grafana.axolotl-shark.ts.net:3100/loki/api/v1/push"
      }
    }

    loki.relabel "journal" {
      forward_to = []

      rule {
        source_labels = ["__journal__systemd_unit"]
        target_label  = "unit"
      }
      rule {
        source_labels = ["__journal_syslog_identifier"]
        target_label  = "app"
      }
      rule {
        source_labels = ["__journal_priority_keyword"]
        target_label  = "detected_level"
      }
      rule {
        source_labels = ["__journal_priority_keyword"]
        regex         = "emerg|alert|crit"
        target_label  = "detected_level"
        replacement   = "critical"
      }
      rule {
        source_labels = ["__journal_priority_keyword"]
        regex         = "err"
        target_label  = "detected_level"
        replacement   = "error"
      }
      rule {
        source_labels = ["__journal_priority_keyword"]
        regex         = "warning"
        target_label  = "detected_level"
        replacement   = "warn"
      }
      rule {
        source_labels = ["__journal_priority_keyword"]
        regex         = "notice"
        target_label  = "detected_level"
        replacement   = "info"
      }
    }

    loki.source.journal "atlas" {
      max_age       = "12h"
      relabel_rules = loki.relabel.journal.rules
      labels        = {job = "journal", host = "atlas"}
      forward_to    = [loki.write.grafana.receiver]
    }
  '';
}
