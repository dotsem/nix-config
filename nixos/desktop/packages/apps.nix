{ config, pkgs, lib, inputs, ... }: {
  config = {
    environment.systemPackages = map (app: app.nix)
      (builtins.filter (app: app ? nix) (import ../../../common/desktop/apps.nix {
        inherit pkgs inputs;
        fullProfile = config.custom.desktop.fullProfile.enable;
      }))
    ++ (with pkgs; [
      # linux-only desktop base; apps shared with darwin live in common/desktop/apps.nix
      networkmanager-openvpn
      mousepad

      # desktop utilities & file managers
      baobab
      libnotify
      thunar
      thunar-archive-plugin
      xarchiver
      zenity
      networkmanagerapplet
      udiskie
      gnome-keyring
      seahorse
      libsecret
      steam-run

      # thumbnailers & document support
      tumbler
      ffmpegthumbnailer
      libgsf
      poppler

      # wayland / compositor utilities
      brightnessctl
      fuzzel
      grim
      hyprlock
      hyprpicker
      mangohud
      matugen
      monique
      nwg-look
      slurp
      wl-clipboard
      wl-mirror
      wl-screenrec
      wtype

      # base utilities
      pavucontrol
      playerctl
      blueman
    ]) ++ (lib.optionals config.custom.desktop.fullProfile.enable (with pkgs; [
      # heavy / secondary applications
      # productivity & office
      qalculate-gtk

      # media & audio creation
      ardour
      cava
      easyeffects
      crosspipe
      guitarix
      celluloid
      openshot-qt

      # graphics tools
      feh
      imagemagick
      loupe

      # gaming
      lutris

      # remote access & diagnostics
      remmina
      tmog
      bitwarden-cli

      # virtualization management
      virt-manager

      # other tools
      simple-scan
    ]));
  };
}
