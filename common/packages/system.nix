{ config, pkgs, ... }: {
  imports = [ ./shell.nix ];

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

    # terminal alternatives
    ripgrep-all

    # system monitoring & diagnostics
    glances
    inxi
    smartmontools
    strace
    stress
    hwinfo
    cpulimit
    dmidecode
    sshs
    usbutils
    tuptime

    # file & archive
    rclone
    unrar
    upx

    # networking & security
    nmap
    whois
    wakeonlan

    # firmware flashing
    heimdall

    # terminal utilities & tools
    chafa
    cowsay
    dos2unix
    dosfstools
    parallel
    patch
    plocate
    pv
    ueberzugpp
    v4l-utils
    xxhash
    rustdesk-flutter
  ];
}
