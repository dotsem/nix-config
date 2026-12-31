{
  config,
  pkgs,
  lib,
  hosts,
  modulesPath,
  ...
}:
let
  dns = import ../../../lib/dns.nix;
in
{
  imports = [
    (modulesPath + "/virtualisation/proxmox-lxc.nix")
    ../../../nixos/core/default.nix
    ../../../nixos/server/default.nix
  ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  networking.hostName = lib.mkDefault "adguard-home";

  sops.defaultSopsFile = ./secrets.yaml;

  networking.nameservers = lib.mkForce (dns.resolvers ++ [ (builtins.head dns.fallback.resolvers) ]);

  # Disable systemd-resolved so AdGuard Home can bind to port 53
  services.resolved.enable = false;

  # Enable AdGuard Home
  services.adguardhome = {
    enable = true;
    mutableSettings = false;
    settings = {
      http = {
        # no users configured: only nginx and ssh tunnels may reach the writable UI
        address = "127.0.0.1:3000";
      };
      dns = {
        bind_hosts = [ "0.0.0.0" ];
        port = 53;
        bootstrap_dns = dns.resolvers ++ dns.fallback.resolvers;
        upstream_dns = dns.doh;
        fallback_dns = dns.fallback.doh;
        # the fallback only starts after this, and at the default 10s clients have already given up
        upstream_timeout = "1s";
      };
      filtering = {
        protection_enabled = true;
        filtering_enabled = true;
        rewrites_enabled = true;
        parental_enabled = false;
        safe_search = {
          enabled = false;
        };
        rewrites = lib.mapAttrsToList (name: host: {
          domain = host.domain;
          answer = host.ip;
          enabled = true;
        })  (lib.filterAttrs (_: host: host ? domain) hosts);
      };
      filters = map (url: { enabled = true; inherit url; }) [
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt"  # AdGuard DNS Filter
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_7.txt"  # Smart-TV Blocklist
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_11.txt" # URLhaus Malicious URLs
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_12.txt" # Dandelion Sprout's Anti-Malware
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_30.txt" # Phishing URL Blocklist
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_48.txt" # HaGeZi Multi PRO
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_52.txt" # HaGeZi Encrypted DNS Bypass
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_63.txt" # HaGeZi Windows/Office Tracker
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_67.txt" # HaGeZi Apple Tracker
        "https://adguardteam.github.io/HostlistsRegistry/assets/filter_71.txt" # HaGeZi DNS Rebind Protection
      ];
    };
  };

  # Read-only web UI. AdGuard has no read-only role, but its API only changes state through
  # POST/PUT/DELETE, so letting GET through is enough to monitor.
  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    virtualHosts."adguard" = {
      default = true;
      locations."/" = {
        proxyPass = "http://127.0.0.1:3000";
        # The UI takes any 403 for an expired session and jumps to /login.html, so refuse writes with 405.
        extraConfig = ''
          limit_except GET { deny all; }
          error_page 403 = @readonly;
        '';
      };
      locations."@readonly".return = "405 'read-only, change it in nix-config'";
      # update check, sent as a POST on every page load
      locations."= /control/version.json".proxyPass = "http://127.0.0.1:3000";
      # there are no users to log in as, "Sign out" would otherwise strand you here
      locations."= /login.html".return = "302 /";
      # a lookup despite being a POST, the dashboard and query log use it for client names
      locations."= /control/clients/search".proxyPass = "http://127.0.0.1:3000";
    };
  };

  networking.firewall.allowedTCPPorts = [ 53 80 ];
  networking.firewall.allowedUDPPorts = [ 53 ];
}
