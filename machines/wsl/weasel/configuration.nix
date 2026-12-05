{ config, lib, ... }: {
  wsl = {
    enable = true;
    defaultUser = config.custom.username;
  };

  networking.hostName = "weasel";

  nixpkgs.config.allowUnfree = true;

  virtualisation.docker.enable = true;
  users.users.${config.custom.username}.extraGroups = [ "docker" ];

  # Corporate networks often intercept TLS with their own root CA, which breaks
  # nix substituters and git over https. Drop the CA file next to this config:
  # security.pki.certificateFiles = [ ./company-root-ca.crt ];
}
