{ config, lib, ... }: {
  imports = [ ../../../common/packages/shell.nix ];

  wsl = {
    enable = true;
    defaultUser = config.custom.username;
    # Windows' PATH adds ~60 dirs on /mnt/c (slow 9p mounts); every lookup of a
    # missing command walks them all, which tripled fish startup (1.4s vs 0.45s).
    wslConf.interop.appendWindowsPath = false;
  };

  # only the Windows dirs the shell actually uses: clip.exe, explorer.exe, wsl.exe
  environment.extraInit = ''
    export PATH="$PATH:/mnt/c/Windows/System32:/mnt/c/Windows"
  '';

  networking.hostName = "weasel";

  nixpkgs.config.allowUnfree = true;

  virtualisation.docker.enable = true;
  # start docker on first use (socket activation) instead of at boot: it was 1s of the 1.6s boot
  virtualisation.docker.enableOnBoot = false;
  users.users.${config.custom.username}.extraGroups = [ "docker" ];

  # Corporate networks often intercept TLS with their own root CA, which breaks
  # nix substituters and git over https. Drop the CA file next to this config:
  # security.pki.certificateFiles = [ ./company-root-ca.crt ];
}
