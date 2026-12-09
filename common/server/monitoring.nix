{
  config,
  lib,
  hosts,
  ...
}:
let
  docker = config.virtualisation.docker.enable;
  host = config.networking.hostName;
  enrolled = config.services.alloy.enable;
  scraper = if host == "lonely-lodge" then "172.29.91.3" else hosts.lonely-lodge.ip;
in
{
  # System metrics exporter for Prometheus
  services.prometheus.exporters.node = {
    enable = true;
    enabledCollectors = [ "systemd" ];
    port = 9100;
    listenAddress = "0.0.0.0";
  };

  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s ${scraper} --dport 9100 -j nixos-fw-accept
  '';

  services.alloy.enable = lib.mkDefault true;
  sops.secrets = lib.mkIf enrolled (lib.genAttrs [ "client_cert" "client_key" ] (_: {
    sopsFile = ../../machines/server + "/${host}/logging/secrets.yaml";
    restartUnits = [ "alloy.service" ];
  }));
  systemd.services.alloy.serviceConfig.LoadCredential = lib.mkIf enrolled [
    "cert:${config.sops.secrets.client_cert.path}"
    "key:${config.sops.secrets.client_key.path}"
  ];
  # unit uses DynamicUser, so docker socket access goes via supplementary group
  systemd.services.alloy.serviceConfig.SupplementaryGroups = lib.mkIf (docker && enrolled) [ "docker" ];

  environment.etc."alloy/config.alloy".text = ''
    loki.write "default" {
      endpoint {
        url = "https://lonely-lodge.home:3100/loki/api/v1/push"
        tls_config {
          ca_file   = "${./loki-ca.pem}"
          cert_file = "/run/credentials/alloy.service/cert"
          key_file  = "/run/credentials/alloy.service/key"
        }
      }
    }

    loki.relabel "journal" {
      forward_to = []
      rule {
        source_labels = ["__journal__systemd_unit"]
        target_label  = "unit"
      }
    }

    loki.source.journal "journal" {
      max_age       = "12h"
      relabel_rules = loki.relabel.journal.rules
      labels        = {
        job  = "systemd-journal",
        host = "${config.networking.hostName}",
      }
      forward_to    = [loki.write.default.receiver]
    }
  ''
  + lib.optionalString docker ''

    discovery.docker "containers" {
      host = "unix:///var/run/docker.sock"
    }

    loki.relabel "docker" {
      forward_to = []
      rule {
        source_labels = ["__meta_docker_container_name"]
        regex         = "/(.*)"
        target_label  = "container"
      }
      rule {
        source_labels = ["__meta_docker_container_image"]
        target_label  = "image"
      }
    }

    loki.source.docker "containers" {
      host          = "unix:///var/run/docker.sock"
      targets       = discovery.docker.containers.targets
      relabel_rules = loki.relabel.docker.rules
      forward_to    = [loki.process.docker.receiver]
    }

    loki.process "docker" {
      stage.regex {
        expression = `.*\[(?P<level>[A-Z ]+)\].*`
      }
      stage.labels {
        values = { level = "" }
      }
      stage.match {
        selector = `{container="gostrategy-backend"} |= "[SECURITY]"`
        stage.static_labels {
          values = { security_event = "true" }
        }
      }
      forward_to = [loki.write.default.receiver]
    }
  '';
}
