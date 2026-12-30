{
  modulesPath,
  ...
}:
{
  imports = [
    (modulesPath + "/virtualisation/proxmox-lxc.nix")
    ../../../nixos/core/default.nix
    ../../../nixos/server/default.nix
  ];

  custom.server.sopsPassword.enable = false;
  # template has no name of its own; keep the CT name proxmox writes to /etc/hostname
  proxmoxLXC.manageHostName = false;
}
