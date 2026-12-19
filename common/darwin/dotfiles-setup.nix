{ config, pkgs, ... }:
let
  sync = import ../../lib/dotfiles-sync.nix { inherit pkgs; url = config.custom.dotfilesUrl; };
in
{
  # darwin counterpart of common/core/dotfiles-setup.nix: systemd doesn't exist here
  launchd.user.agents.dotfiles-setup = {
    command = "${sync}/bin/dotfiles-sync shared macos";
    serviceConfig = {
      RunAtLoad = true;
      # retry until it succeeds: covers the network not being up yet at first login
      KeepAlive.SuccessfulExit = false;
      ThrottleInterval = 60;
      StandardOutPath = "/tmp/dotfiles-setup.log";
      StandardErrorPath = "/tmp/dotfiles-setup.log";
    };
  };
}
