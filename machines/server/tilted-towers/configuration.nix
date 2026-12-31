{
  config,
  lib,
  hosts,
  ...
}:
let
  dns = import ../../../lib/dns.nix;
in
{
  # Deliberately does not import common/core, nixos/core or nixos/server wholesale: an isolated agent
  # host only gets the shared modules it needs, so new ones have to be opted into here.
  # users.nix is the single source for sem and the root deploy keys (just rebuild uses root@ip).
  imports = [
    ../../../common/core/shell.nix
    ../../../common/core/packages.nix
    ../../../nixos/core/users.nix
    ../../../nixos/core/packages.nix
    ../../../nixos/core/security.nix
    ../../../nixos/server/motd.nix
    ../../../nixos/server/monitoring.nix
    ../../../nixos/server/sops.nix
    ./hardware-configuration.nix
    ../../../nixos/disko-config.nix
    ./agents.nix
    ./github-app.nix
    ./egress.nix
  ];

  # define agents here
  #! manual post-install: run `claude login` / `codex login` as each agent
  #! `github = { slug, clientId, botId }` lets an agent act as its own GitHub App, see github-app.nix
  custom.agents.users.jonesy = {
    port = 3773;
    providers = [ "codex" "claude" ];
    github = {
      slug = "jonesywannabe46";
      clientId = "Iv23liDNME871T4DpPk2";
      botId = 374449413;
    };
  };
  custom.agents.users.peely = {
    port = 3774;
    providers = [ "codex" ];
    github = {
      slug = "peelydeservedbetter";
      clientId = "Iv23liK7OTbDPDotw33p";
      botId = 374448804;
    };
  };

  networking.hostName = "tilted-towers";
  time.timeZone = "Europe/Brussels";
  custom.server.description = "Isolated AI agent host (T3 Code + Codex)";
  system.stateVersion = "25.11";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  disko.devices.disk.main.device = "/dev/sda";
  services.qemuGuest.enable = true;

  networking.useDHCP = false;
  networking.interfaces.ens18.ipv4.addresses = [
    {
      address = hosts.tilted-towers.ip;
      prefixLength = hosts.tilted-towers.prefixLength;
    }
  ];
  networking.defaultGateway = {
    address = hosts.tilted-towers.gateway;
    interface = "ens18";
  };
  # public resolvers: the LAN resolver (adguard) is in the blocked private range
  networking.nameservers = dns.resolvers ++ [ (builtins.head dns.fallback.resolvers) ];

  # core/security.nix sets "no"; just rebuild deploys as root@ip
  services.openssh.settings.PermitRootLogin = lib.mkForce "prohibit-password";
  sops.defaultSopsFile = ./secrets.yaml;
  sops.secrets.tailscale_auth_key = { };
  services.tailscale = {
    enable = true;
    authKeyFile = config.sops.secrets.tailscale_auth_key.path;
    # MagicDNS resolver (100.100.100.100) sits in the blocked tailnet range
    extraUpFlags = [ "--accept-dns=false" "--hostname=tilted-towers" ];
  };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
}
