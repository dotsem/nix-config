{ config, pkgs, ... }:
{
  environment.systemPackages = (import ../../common/core/packages.nix pkgs) ++ (with pkgs; [
    nettools
    pciutils
    usbutils
  ]);
}
