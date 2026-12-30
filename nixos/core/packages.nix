{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    nettools
    pciutils
    usbutils
  ];
}
