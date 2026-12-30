{ config, pkgs, ... }: {
  # Enable Docker daemon
  virtualisation.docker = {
    enable = true;
    enableOnBoot = true;
    # Once the 172.x pool runs out docker falls back to 192.168.0.0/20, which claims
    # the home router's 192.168.0.1 and hijacks OPNsense's WAN gateway via ARP.
    daemon.settings.default-address-pools = [
      { base = "172.16.0.0/12"; size = 24; }
    ];
  };

  # Enable Libvirtd (KVM/QEMU) virtualization for Android VMs and emulators
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      runAsRoot = false;
    };
  };

  environment.systemPackages = with pkgs; [
    android-tools
  ];

  # Dynamically add the custom user to required virtualization groups
  users.users.${config.custom.username}.extraGroups = [
    "docker"
    "libvirtd"
  ];
}
