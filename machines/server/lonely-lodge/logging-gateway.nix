{ config, hosts, lib, ... }:
{
  sops.secrets = lib.genAttrs [ "server_cert" "server_key" ] (_: {
    sopsFile = ./logging/secrets.yaml;
    owner = config.services.nginx.user;
    restartUnits = [ "nginx.service" ];
  }) // {
    loki_key = { sopsFile = ./logging/backend/secrets.yaml; uid = 10001; restartUnits = [ "logging-stack.service" ]; };
    gateway_key = { sopsFile = ./logging/backend/secrets.yaml; owner = config.services.nginx.user; restartUnits = [ "nginx.service" ]; };
    grafana_key.sopsFile = ./logging/backend/secrets.yaml;
  };

  # The private key placeholder contains a JSON string, including escaped PEM newlines.
  sops.templates."loki-datasource.yaml" = {
    uid = 472;
    restartUnits = [ "logging-stack.service" ];
    content = builtins.replaceStrings [ "\"KEY\"" ] [ config.sops.placeholder.grafana_key ] (builtins.toJSON {
      apiVersion = 1;
      datasources = [{
        name = "gostrategy-loki";
        uid = "gostrategy-loki";
        type = "loki";
        access = "proxy";
        url = "https://loki:3100";
        jsonData = { tlsAuth = true; tlsAuthWithCACert = true; };
        secureJsonData = {
          tlsCACert = builtins.readFile ./logging/backend/ca.pem;
          tlsClientCert = builtins.readFile ./logging/backend/grafana.pem;
          tlsClientKey = "KEY";
        };
      }];
    });
  };

  environment.etc."logging/backend-ca.pem".source = ./logging/backend/ca.pem;
  environment.etc."logging/loki.pem".source = ./logging/backend/loki.pem;

  services.nginx = {
    enable = true;
    virtualHosts = {
      "loki-ingest" = {
        listen = [{ addr = hosts.lonely-lodge.ip; port = 3100; ssl = true; }];
        sslCertificate = config.sops.secrets.server_cert.path;
        sslCertificateKey = config.sops.secrets.server_key.path;
        extraConfig = ''
          ssl_client_certificate ${../../../common/server/loki-ca.pem};
          ssl_verify_client on;
        '';
        locations."= /loki/api/v1/push" = {
          proxyPass = "https://172.29.91.2:3100/loki/api/v1/push";
          extraConfig = ''
            proxy_ssl_trusted_certificate ${./logging/backend/ca.pem};
            proxy_ssl_name loki;
            proxy_ssl_verify on;
            proxy_ssl_certificate ${./logging/backend/gateway.pem};
            proxy_ssl_certificate_key ${config.sops.secrets.gateway_key.path};
            limit_except POST { deny all; }
            client_max_body_size 16m;
          '';
        };
        locations."/".return = "404";
      };
      "prometheus-health" = {
        listen = [{ addr = hosts.lonely-lodge.ip; port = 9090; }];
        locations."= /-/healthy" = {
          proxyPass = "http://172.29.91.3:9090";
          extraConfig = ''
            allow ${hosts.lobby.ip};
            deny all;
          '';
        };
        locations."/".return = "404";
      };
    };
  };
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -s ${hosts.lobby.ip} -p tcp --dport 9090 -j nixos-fw-accept
  '';
}
