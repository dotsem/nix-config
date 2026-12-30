{ config, lib, ... }: {
  options.custom = {
    username = lib.mkOption {
      type = lib.types.str;
      default = "sem";
      description = "Default system username";
    };
    dotfilesUrl = lib.mkOption {
      type = lib.types.str;
      default = "https://github.com/dotsem/dotfiles.git";
      description = "URL of the user dotfiles git repository";
    };
    # shared by NixOS desktops and darwin: both read it through common/desktop/apps.nix
    desktop.fullProfile.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "whether to install heavy GUI, development, media creation, and gaming applications. the <host>-minimal flake outputs set it to false for a fast first install.";
    };
    isDesktop = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether this system is a desktop workstation";
    };
  };
}
