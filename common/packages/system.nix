{ config, pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    # shell & terminal
    xsel
    xclip
    kitty

    # wayland utilities
    wev
    ydotool
    gpu-screen-recorder
    hyprsunset
    hyprpaper
    hyprshot

    # system monitoring & diagnostics
    inxi
    smartmontools
    strace
    stress
    hwinfo
    cpulimit
    dmidecode
    usbutils
    tuptime

    # firmware flashing
    heimdall

    # terminal utilities & tools
    dosfstools
    plocate
    v4l-utils
    rustdesk-flutter
  ];
}
