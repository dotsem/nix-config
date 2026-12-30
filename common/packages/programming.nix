{ config, pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    meld
    # nix gcc on darwin shadows the xcode clang toolchain, so it stays linux-only
    gcc
  ];
}
