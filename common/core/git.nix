{ config, ... }: {
  programs.git = {
    enable = true;
    config = import ../../lib/git-config.nix config.custom;
  };
}
