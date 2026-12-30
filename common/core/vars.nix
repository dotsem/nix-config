{ lib, ... }: {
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
  };
}
