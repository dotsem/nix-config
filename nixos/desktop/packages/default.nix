{ pkgs, ... }: {
  imports = [
    ./programming.nix
    ./apps.nix
    ./system.nix
  ];

  environment.systemPackages = import ../../../common/desktop/cli.nix pkgs;
}
