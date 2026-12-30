# Baseline tools for every host, NixOS and darwin alike.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    git
    vim
    wget
    curl
    btop
    unzip
    zip
    fastfetch
    tmux
  ];
}
