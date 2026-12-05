{ pkgs, ... }: {
  # Terminal tools the shared fish config expects, without any desktop packages.
  # Imported by system.nix (desktops) and directly by headless hosts like weasel.
  environment.systemPackages = with pkgs; [
    # prompt, history, navigation
    starship
    zoxide
    fnm
    atuin
    # fish sets RUSTC_WRAPPER=sccache, so cargo fails without it
    sccache

    # terminal alternatives
    bat
    duf
    eza
    fd
    fzf
    ripgrep
    sd

    # files
    lf
    rsync
    stow
    p7zip
    unzip

    htop
  ];
}
