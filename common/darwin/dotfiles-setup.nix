{ config, pkgs, lib, ... }:
let
  sync = import ../../lib/dotfiles-sync.nix { inherit pkgs; url = config.custom.dotfilesUrl; };
  progDirs = import ../../lib/prog-dirs.nix lib;
  # the standard home folders already exist on macos, only the project tree is ours
  setup = pkgs.writeShellScript "dotfiles-setup" ''
    mkdir -p ${progDirs}
    exec ${sync}/bin/dotfiles-sync shared macos
  '';
in
{
  # darwin counterpart of common/core/dotfiles-setup.nix: systemd doesn't exist here
  launchd.user.agents.dotfiles-setup = {
    command = "${setup}";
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
