{ config, lib, ... }: {
  # containers and WSL get their network from the host
  networking.networkmanager.enable = lib.mkDefault (!config.boot.isContainer && !config.custom.isWsl);
  # wpa_supplicant is irrelevant inside LXC containers
  systemd.services.wpa_supplicant.enable = lib.mkIf config.boot.isContainer false;
}
