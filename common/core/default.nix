# Baseline for every host: macos, linux desktops and servers.
{
  imports = [
    ./vars.nix
    ./nix.nix
    ./shell.nix
    ./packages.nix
    ./sops.nix
  ];
}
