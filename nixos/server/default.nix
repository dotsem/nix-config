{ config, pkgs, lib, options, ... }:
{
  imports = [
    ./boot.nix
    ./deploys.nix
    ./security.nix
    ./monitoring.nix
    ./motd.nix
    ./networking.nix
    ./port-allowlist.nix
    ./sops.nix
  ];

  config = {
    virtualisation.docker.package = lib.mkDefault (pkgs.docker_29 or pkgs.docker);

    # every flake bump is a full ~2G closure; 8G LXC roots can't hold a week of them
    nix.gc = {
      dates = "daily";
      options = "--delete-older-than 2d";
    };
  }
  # proxmox-lxc otherwise forces hostName to "", which blanks the loki host label and motd.
  # Guarded because VMs don't import proxmox-lxc, so the option doesn't exist there.
  // lib.optionalAttrs (options ? proxmoxLXC) {
    proxmoxLXC.manageHostName = lib.mkDefault true;
  };
}
