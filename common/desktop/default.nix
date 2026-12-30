# Shared by macos and the linux desktops.
{ lib, ... }: {
  # apps.nix is a list, not a module: each os picks its own field (nix or cask) from it
  imports = [
    ./cli.nix
    ./fonts.nix
  ];

  options.custom.desktop.fullProfile.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "whether to install heavy GUI, development, media creation, and gaming applications. the <host>-minimal flake outputs set it to false for a fast first install.";
  };

  # vscode, spotify and steam, plus nvidia and hardware.enableAllFirmware on nixos
  config.nixpkgs.config.allowUnfree = true;
}
