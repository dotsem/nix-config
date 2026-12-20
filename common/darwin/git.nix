{ config, lib, pkgs, ... }:
let
  gitconfig = pkgs.writeText "gitconfig"
    (lib.generators.toGitINI (import ../../lib/git-config.nix config.custom));
  home = config.users.users.${config.custom.username}.home;
in
{
  # nix-darwin has no programs.git, and apple's /usr/bin/git (first in PATH, used by editors)
  # never reads /etc/gitconfig. ~/.gitconfig is the one file every git reads; a read-only store
  # symlink keeps it declarative, so `git config --global` fails instead of drifting.
  system.activationScripts.postActivation.text = ''
    ln -sfn ${gitconfig} "${home}/.gitconfig"
  '';
}
