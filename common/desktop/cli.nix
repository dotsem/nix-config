# Workstation CLI tools shared by NixOS desktops and darwin; everything here must build on aarch64-darwin.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    # shell & terminal
    starship
    zoxide
    atuin
    sccache

    # terminal alternatives
    bat
    duf
    eza
    fd
    fzf
    ripgrep
    ripgrep-all
    sd

    # monitoring
    glances
    htop

    # file & archive
    lf
    p7zip
    rclone
    rsync
    stow
    unzip
    unrar
    upx

    # networking & security
    nmap
    whois
    wakeonlan

    # terminal utilities & tools
    chafa
    cowsay
    dos2unix
    parallel
    patch
    pv
    ueberzugpp
    xxhash

    # devops & cloud
    k9s
    kubectl
    kubernetes-helm
    kind
    ansible
    docker-compose
    openvpn

    # utilities
    jq
    yq
    gh
    tldr
    nixfmt
    golangci-lint
    just
    lefthook
    neovim
    sqlite
    sqlc
    uv
    lazygit
    copier

    # build toolchains
    gnumake
    cmake
    ninja
    ccache
    clang-tools

    # languages & runtimes
    go
    govulncheck
    go-task
    rustc
    cargo
    bun
    pnpm
    php
    php.packages.composer
    dotnet-sdk
    jdk21
    claude-code
    azure-functions-core-tools
    android-tools
  ];
}
