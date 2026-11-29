{
  modulesPath,
  ...
}:
{
  imports = [
    (modulesPath + "/virtualisation/proxmox-lxc.nix")
    ../../../common/core/default.nix
    ../../../common/server/default.nix
  ];

  custom.server.sopsPassword.enable = false;
  # template has no name of its own; keep the CT name proxmox writes to /etc/hostname
  proxmoxLXC.manageHostName = false;
}
