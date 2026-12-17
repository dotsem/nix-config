{ config, pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    meld
    zap
    # nix gcc on darwin shadows the xcode clang toolchain, so it stays linux-only
    gcc
  ];
}
