{ config, pkgs, lib, ... }:
let
  sync = import ../../lib/dotfiles-sync.nix { inherit pkgs; url = config.custom.dotfilesUrl; };
  progDirs = import ../../lib/prog-dirs.nix lib;
in
{
  options.custom.isDesktop = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Whether this system is a desktop workstation";
  };

  config.systemd.user.services.dotfiles-setup = {
    description = "Create user directory structures and sync dotfiles via GNU Stow";
    wantedBy = [ "default.target" ];
    restartIfChanged = false;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -euo pipefail

      mkdir -p $HOME/.config
      ${lib.optionalString config.custom.isDesktop ''
        mkdir -p $HOME/Downloads $HOME/Documents $HOME/Desktop $HOME/Music $HOME/Pictures $HOME/Videos
        mkdir -p ${progDirs}
      ''}

      # first boot only: user units can't order on network-online.target, so wait for dns here
      if [ ! -d "$HOME/.dotfiles" ]; then
        for i in {1..12}; do
          ${pkgs.getent}/bin/getent ahosts github.com >/dev/null 2>&1 && break
          echo "waiting for network/dns (attempt $i/12)..."
          sleep 5
        done
      fi

      ${if config.custom.isDesktop then ''
        ${sync}/bin/dotfiles-sync shared linux
      '' else ''
        # servers get the headless part of shared only
        SKIP="alacritty claude codex t3 zed" ${sync}/bin/dotfiles-sync shared
      ''}
    '';
  };
}
