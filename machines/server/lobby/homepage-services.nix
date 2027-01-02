{ hosts }:
[
  {
    "Infrastructure" = [
      {
        "nasaPC" = {
          icon = "si-windows10";
          href = "/api/wake-nasapc";
          description = "Click to Wake on LAN";
          siteMonitor = "http://${hosts.lobby.ip}:9099/status";
        };
      }
      {
        "Cloudflare" = {
          icon = "cloudflare.png";
          href = "https://dash.cloudflare.com";
        };
      }
      {
        "GitHub" = {
          icon = "github.png";
          href = "https://github.com/dotsem?tab=repositories";
        };
      }
      {
        "Reboot-Van" = {
          icon = "proxmox.png";
          href = "https://${hosts.reboot-van.ip}:8006";
          widget = {
            type = "proxmox";
            url = "https://${hosts.reboot-van.ip}:8006";
            username = "lobby@pve!homepage";
            password = "{{HOMEPAGE_VAR_PROXMOX_KEY}}";
            node = "rebootvan";
          };
        };
      }
      {
        "Supply-Drop" = {
          icon = "proxmox.png";
          href = "https://${hosts.supply-drop.ip}:8006";
          widget = {
            type = "proxmox";
            url = "https://${hosts.supply-drop.ip}:8006";
            username = "lobby@pve!homepage";
            password = "{{HOMEPAGE_VAR_PROXMOX_KEY}}";
            node = "supplydrop";
          };
        };
      }
      {
        "Zero Point" = {
          icon = "proxmox.png";
          href = "https://${hosts.zero-point.ip}:8006";
          widget = {
            type = "proxmox";
            url = "https://${hosts.zero-point.ip}:8006";
            username = "lobby@pve!homepage";
            password = "{{HOMEPAGE_VAR_PROXMOX_KEY}}";
            node = "zeropoint";
          };
        };
      }
    ];
  }
  {
    "Networking" = [
      {
        "AdGuard Home" = {
          icon = "adguard-home.png";
          href = "http://${hosts.adguard-home.ip}";
          widget = {
            type = "adguard";
            url = "http://${hosts.adguard-home.ip}";
          };
        };
      }
      {
        "AdGuard Home ZP" = {
          icon = "adguard-home.png";
          href = "http://${hosts.adguard-home-zp.ip}";
          widget = {
            type = "adguard";
            url = "http://${hosts.adguard-home-zp.ip}";
          };
        };
      }
      {
        "OPNsense" = {
          icon = "opnsense.png";
          href = "http://${hosts.flush-factory.ip}/";
        };
      }
      {
        "Netgear Switch" = {
          icon = "netgear.png";
          href = "http://${hosts.netgear-switch.ip}/login.cgi";
        };
      }
      {
        "Tailscale" = [
          {
            "Flush Factory" = {
              icon = "tailscale.png";
              href = "https://console.tailscale.com/admin/machines";
              widget = {
                type = "tailscale";
                deviceid = "nQr8NoUgZe11CNTRL";
                key = "{{HOMEPAGE_VAR_TAILSCALE_KEY}}";
              };
            };
          }
          {
            "Tailscale LXC" = {
              icon = "tailscale.png";
              href = "https://console.tailscale.com/admin/machines";
              widget = {
                type = "tailscale";
                deviceid = "njYm5oWd4w11CNTRL";
                key = "{{HOMEPAGE_VAR_TAILSCALE_KEY}}";
              };
            };
          }
          {
            "ToasterBTW" = {
              icon = "tailscale.png";
              href = "https://console.tailscale.com/admin/machines";
              widget = {
                type = "tailscale";
                deviceid = "nPsj49Gwp921CNTRL";
                key = "{{HOMEPAGE_VAR_TAILSCALE_KEY}}";
              };
            };
          }
          {
            "Geen Telefoon" = {
              icon = "tailscale.png";
              href = "https://console.tailscale.com/admin/machines";
              widget = {
                type = "tailscale";
                deviceid = "nMA39HdmhW11CNTRL";
                key = "{{HOMEPAGE_VAR_TAILSCALE_KEY}}";
              };
            };
          }
        ];
      }
    ];
  }
  {
    "Monitoring" = [
      {
        "Status Pages" = [
          {
            "Public Projects" = {
              icon = "gatus.png";
              href = "https://uptime.dotsem.be";
              siteMonitor = "https://uptime.dotsem.be";
            };
          }
          {
            "Homelab Internal" = {
              icon = "gatus.png";
              href = "https://uptime-internal.dotsem.be";
              siteMonitor = "http://${hosts.lobby.ip}:4001";
            };
          }
          {
            "External Stalker" = {
              icon = "gatus.png";
              href = "https://uptime-stalker.dotsem.be";
              siteMonitor = "http://${hosts.lobby.ip}:4002";
            };
          }
        ];
      }
      {
        "Grafana" = {
          icon = "grafana.png";
          href = "https://grafana.dotsem.be";
          siteMonitor = "https://grafana.dotsem.be";
        };
      }
      {
        "Dashboards" = [
          {
            "Server Snack" = {
              icon = "/assets/grafana-alerts-dashboard.png";
              href = "https://grafana.dotsem.be/d/server-snack-overview";
            };
          }
          {
            "GoStrategy Operations" = {
              icon = "gomft.png";
              href = "https://grafana.dotsem.be/d/gostrategy-ops";
            };
          }
        ];
      }
      {
        "Prometheus" = {
          icon = "prometheus.png";
          href = "http://${hosts.lonely-lodge.ip}:9090/targets";
        };
      }
      {
        "Push Alerts (ntfy)" = {
          icon = "ntfy.png";
          href = "https://ntfy.dotsem.be";
          siteMonitor = "https://ntfy.dotsem.be";
        };
      }
    ];
  }
  {
    "Applications" = [
      {
        "Production" = [
          {
            "World Wide Bulb" = {
              icon = "/assets/bulb.png";
              href = "https://wwb.dotsem.be";
              siteMonitor = "https://wwb.dotsem.be";
            };
          }
          {
            "GoStrategy" = {
              icon = "gomft.png";
              href = "https://gostrategy.dotsem.be";
              siteMonitor = "https://gostrategy.dotsem.be";
            };
          }
          {
            "dotminos" = {
              icon = "https://dotminos.dotsem.be/favicon.svg";
              href = "https://dotminos.dotsem.be";
              siteMonitor = "https://dotminos.dotsem.be";
            };
          }
          {
            "Portfolio" = {
              icon = "/assets/favicon.png";
              href = "https://dotsem.be";
              siteMonitor = "https://dotsem.be";
            };
          }
        ];
      }
      {
        "Staging" = [
          {
            "World Wide Bulb" = {
              icon = "/assets/bulb.png";
              href = "https://staging-wwb.dotsem.be";
              siteMonitor = "https://staging-wwb.dotsem.be";
            };
          }
          {
            "dotminos" = {
              icon = "https://staging-dotminos.dotsem.be/favicon.svg";
              href = "https://staging-dotminos.dotsem.be";
              siteMonitor = "https://staging-dotminos.dotsem.be";
            };
          }
          {
            "GoStrategy" = {
              icon = "gomft.png";
              href = "https://staging-gostrategy.dotsem.be";
              siteMonitor = "https://staging-gostrategy.dotsem.be";
            };
          }
        ];
      }
    ];
  }
  {
    "Logistics & Home" = [
      {
        "Grocy" = {
          icon = "grocy.png";
          href = "http://${hosts.greasy-grove.ip}";
          siteMonitor = "http://${hosts.greasy-grove.ip}";
        };
      }
      {
        "Homebox" = {
          icon = "homebox.png";
          href = "http://${hosts.greasy-grove.ip}:7745";
          siteMonitor = "http://${hosts.greasy-grove.ip}:7745";
        };
      }
      {
        "KitchenOwl" = {
          icon = "kitchenowl.png";
          href = "http://${hosts.greasy-grove.ip}:8080";
          siteMonitor = "http://${hosts.greasy-grove.ip}:8080";
        };
      }
      {
        "JellyFin" = {
          icon = "jellyfin.png";
          href = "http://${hosts.risky-reels.ip}:8096";
          siteMonitor = "http://${hosts.risky-reels.ip}:8096";
        };
      }
      {
        "PrivateBin" = {
          icon = "privatebin.png";
          href = "https://privatebin.dotsem.be";
          siteMonitor = "http://${hosts.the-vault.ip}";
        };
      }
    ];
  }
]
