{
  config,
  pkgs,
  lib,
  hosts,
  ...
}:
let
  keys = import ../../../lib/keys.nix;
in
{
  imports = [
    ./hardware-configuration.nix
    ../../../nixos/core/default.nix
    ../../../nixos/server/default.nix
  ];

  networking.hostName = "salty-springs";

  sops.defaultSopsFile = ./secrets.yaml;

  # Static IP — values sourced from lib/hosts.nix.
  networking.useDHCP = false;
  networking.interfaces.ens18.ipv4.addresses = [
    {
      address = hosts.salty-springs.ip;
      prefixLength = hosts.salty-springs.prefixLength;
    }
  ];
  networking.defaultGateway = {
    address = hosts.salty-springs.gateway;
    interface = "ens18";
  };

  # Enable QEMU Guest Agent for Proxmox
  services.qemuGuest.enable = true;

  # Enable SSH
  services.openssh.enable = true;
  users.users.sem.openssh.authorizedKeys.keys = [ 
    keys.staging-wwb
    keys.staging-gostrategy
  ];

  # Disk configuration (overriding disko-config.nix default)
  disko.devices.disk.main.device = "/dev/sda";

  # Docker support
  virtualisation.docker.enable = true;
  users.users.sem.extraGroups = [ "docker" ];

  # Minimal packages
  environment.systemPackages = with pkgs; [
    tmux
    vim
    rsync
    docker-compose
  ];

  # backend: only through the ingress, plus prometheus on lonely-lodge
  custom.server.portAllowlist."1011" = [
    hosts.battle-bus.ip
    hosts.battle-bus-sd.ip
    hosts.lonely-lodge.ip
  ];

  custom.server.deploys.dotminos = {
    key = keys.staging-dotminos;
    image = "ghcr.io/dotsem/dotminos";
    port = 2010;
    repo = "dotminos";
    rev = "3b565c3101b04137fbcf92e82075963b432bd66e";
    hash = "sha256-87y9dgRmHOTkD3dwioDH+KafL0oKVkgHJZ5SUJs3dTM=";
  };

  networking.firewall.allowedTCPPorts = [
    22
    # GoStrategy staging
    1010
    1011
    # World Wide Bulb staging
    5010
  ];
}
