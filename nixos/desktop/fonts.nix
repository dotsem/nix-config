{ config, pkgs, ... }: {
  fonts = {
    packages = import ../../common/desktop/fonts.nix pkgs;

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
