{ pkgs, ... }: {
  fonts.packages = with pkgs; [
    fira-code
    jetbrains-mono
    nerd-fonts.fira-code
    nerd-fonts.jetbrains-mono
    material-symbols
  ];
}
