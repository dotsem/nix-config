{ config, lib, ... }: {
  options.custom = {
    username = lib.mkOption {
      type = lib.types.str;
      default = "sem";
      description = "Default system username";
    };
    gitName = lib.mkOption {
      type = lib.types.str;
      default = "Sem Van Broekhoven";
      description = "Global Git name for commits";
    };
    gitEmail = lib.mkOption {
      type = lib.types.str;
      default = "144097969+dotsem@users.noreply.github.com";
      description = "Global Git email address";
    };
    dotfilesUrl = lib.mkOption {
      type = lib.types.str;
      default = "https://github.com/dotsem/dotfiles.git";
      description = "URL of the user dotfiles git repository";
    };
    # shared by NixOS desktops and darwin: both read it through lib/packages/apps.nix
    desktop.fullProfile.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "whether to install heavy GUI, development, media creation, and gaming applications. set to false for rapid bootstrap / minimal installs.";
    };
    isDesktop = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether this system is a desktop workstation";
    };
  };
}
