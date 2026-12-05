{
  config,
  pkgs,
  lib,
  ...
}:
let
  # containers share the host kernel; WSL brings its own kernel and boot loader
  ownsBoot = !config.boot.isContainer && !config.custom.isWsl;
in
{
  boot.loader.systemd-boot.enable = lib.mkIf ownsBoot (!config.boot.loader.limine.enable);
  boot.loader.efi.canTouchEfiVariables = lib.mkIf ownsBoot true;
  boot.loader.grub.enable = false;
  # Modern kernel for newer hardware
  boot.kernelPackages = lib.mkIf ownsBoot pkgs.linuxPackages_latest;
}
