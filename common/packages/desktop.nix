{ config, pkgs, lib, inputs, ... }: {
  imports = [
    ./profile-state.nix
  ];

  config = {
    environment.systemPackages = map (app: app.nix)
      (builtins.filter (app: app ? nix) (import ../../lib/packages/apps.nix {
        inherit pkgs inputs;
        fullProfile = config.custom.desktop.fullProfile.enable;
      }))
    ++ (with pkgs; [
      # linux-only desktop base; apps shared with darwin live in lib/packages/apps.nix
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
      # editors & ides
      android-studio
      flutter
      postman
      insomnia
      jetbrains-toolbox

      # productivity & office
      libreoffice-still
      obsidian
      qalculate-gtk
      staruml

      # media & audio creation
      ardour
      audacity
      cava
      easyeffects
      crosspipe
      guitarix
      celluloid
      openshot-qt

      # graphics & 3d tools
      blender
      feh
      gimp
      imagemagick
      loupe

      # gaming & emulation
      lutris
      prismlauncher

      # remote access & diagnostics
      remmina
      tmog
      bitwarden-cli

      # flashing & hardware utilities
      rpi-imager

      # virtualization management
      virt-manager

      # other tools
      simple-scan
    ]));
  };
}
