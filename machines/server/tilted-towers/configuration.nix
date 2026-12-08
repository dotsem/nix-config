{
  config,
  lib,
  hosts,
  ...
}:
let
  keys = import ../../../lib/keys.nix;
in
{
  # Deliberately does not import common/core or common/server wholesale: no shared users,
  # dotfiles, telemetry (monitoring.nix ships logs to the shared loki) or sops recipients.
  imports = [
    ../../../common/core/packages.nix
    ../../../common/core/security.nix
    ../../../common/server/motd.nix
    ./hardware-configuration.nix
    ../../../common/disko-config.nix
    ./agents.nix
    ./egress.nix
  ];

  # define agents here
  custom.agents.users.jonesy.port = 3773;
  custom.agents.users.peely.port = 3774;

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
  networking.nameservers = [ "1.1.1.1" "9.9.9.9" ];

  # core/security.nix sets "no"; just rebuild deploys as root@ip
  services.openssh.settings.PermitRootLogin = lib.mkForce "prohibit-password";
  # root is the deploy/admin account (just rebuild uses root@ip)
  users.users.root.openssh.authorizedKeys.keys = [
    keys.toasterBTW
    keys.bitwarden
  ];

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
