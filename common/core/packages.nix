{ config, pkgs, ... }:
{
  environment.systemPackages = (import ../../lib/packages/core.nix pkgs) ++ (with pkgs; [
    nettools
    pciutils
    usbutils
  ]);
}
