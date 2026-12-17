{ config, pkgs, ... }: {
  fonts = {
    packages = import ../../lib/packages/fonts.nix pkgs;

    fontconfig = {
      enable = true;
      defaultFonts = {
        monospace = [ "JetBrains Mono" "FiraCode Nerd Font" ];
        sansSerif = [ "DejaVu Sans" ];
        serif = [ "DejaVu Serif" ];
      };
    };
  };
}
