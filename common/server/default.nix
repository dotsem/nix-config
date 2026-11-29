{ config, pkgs, lib, ... }:
{
  imports = [
    ./boot.nix
    ./security.nix
    ./monitoring.nix
    ./motd.nix
    ./networking.nix
    ./sops.nix
  ];

  virtualisation.docker.package = lib.mkDefault (pkgs.docker_29 or pkgs.docker);

  # every flake bump is a full ~2G closure; 8G LXC roots can't hold a week of them
  nix.gc = {
    dates = "daily";
    options = "--delete-older-than 2d";
  };
}
