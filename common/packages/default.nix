{ pkgs, ... }: {
  imports = [
    ./programming.nix
    ./desktop.nix
    ./system.nix
  ];

  environment.systemPackages = import ../../lib/packages/cli.nix pkgs;
}
