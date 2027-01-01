# Set up a new VM

From nothing to a monitored NixOS VM on Proxmox, installed over SSH with `nixos-anywhere`. For a container, which is the default choice, see [new-lxc.md](new-lxc.md).

The order matters: boot the installer first, encrypt the secrets for its SSH host key, then carry that key over into the installed system. That way the VM can decrypt its secrets on first boot.

Placeholders used below:

| Placeholder | Meaning |
| :--- | :--- |
| `<host>` | host name, e.g. `salty-springs` |
| `<ip>` | static address the VM gets, see [`lib/hosts.nix`](../lib/hosts.nix) |
| `<installer-ip>` | temporary DHCP address of the live installer |

The [prerequisites for an LXC](new-lxc.md#before-you-start) apply here too.

## 1. Reserve the name and IP

Same as [step 1 for an LXC](new-lxc.md#1-reserve-the-name-and-ip).

## 2. Create the VM

Upload the NixOS minimal ISO (`x86_64-linux`) to the node's `local` storage under **ISO Images**. Then click **Create VM**. Leave anything not listed at its default.

| Tab | Setting | Value |
| :--- | :--- | :--- |
| General | VM ID | any free ID |
| | Name | `<host>` |
| OS | ISO image | the NixOS minimal ISO |
| | Type | Linux |
| System | Machine | Default (i440fx) |
| | BIOS | **OVMF (UEFI)** |
| | Add EFI Disk | on, and pick a storage |
| | Pre-Enroll keys | **off** |
| | SCSI Controller | VirtIO SCSI single |
| | Qemu Agent | on |
| Disks | Bus/Device | SCSI 0 |
| | Disk size | 32 GiB |
| | Discard | on |
| CPU | Cores | 2 |
| | Type | `host` |
| Memory | Memory | 4096 MiB |
| Network | Bridge | `vmbr0` |
| | Model | VirtIO |

After creating it, set **Options** → **Start at boot** to on, then start the VM.

Some of these have to match the Nix config:

- **OVMF:** the config boots with systemd-boot, which needs UEFI.
- **Pre-Enroll keys off:** leaves Secure Boot off. The bootloader isn't signed, so it wouldn't start otherwise.
- **SCSI 0:** makes the disk appear as `/dev/sda`, which is what disko formats.
- **i440fx:** gives the network interface the name `ens18`. On q35 it is usually different.

The empty disk is skipped on first boot, so the ISO starts. After the install the VM boots from the disk.

## 3. Prepare the installer

In the VM's Proxmox console, set a temporary password for the `nixos` user and look up the network details:

```bash
passwd
ip -br addr
lsblk
```

Note the DHCP address (`<installer-ip>`), the interface name (usually `ens18`) and the disk name (should be `sda`).

**Don't reboot the installer before step 6.** It generates a new host key on every boot, which would invalidate the secrets.

## 4. Add the secrets

Follow [step 4 for an LXC](new-lxc.md#4-add-the-secrets), but scan the installer:

```bash
ssh-keyscan -t ed25519 <installer-ip> | nix run nixpkgs#ssh-to-age
```

## 5. Write the configuration

`machines/server/<host>/hardware-configuration.nix`:

```nix
{ modulesPath, ... }:
{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];
  boot.initrd.availableKernelModules = [ "ahci" "xhci_pci" "virtio_pci" "virtio_scsi" "virtio_blk" "sd_mod" ];
}
```

Don't add `fileSystems` here, disko generates them.

`machines/server/<host>/configuration.nix`:

```nix
{ hosts, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../../nixos/core/default.nix
    ../../../nixos/server/default.nix
  ];

  networking.hostName = "<host>";

  sops.defaultSopsFile = ./secrets.yaml;

  networking.useDHCP = false;
  networking.interfaces.ens18.ipv4.addresses = [
    {
      address = hosts.<host>.ip;
      prefixLength = hosts.<host>.prefixLength;
    }
  ];
  networking.defaultGateway = {
    address = hosts.<host>.gateway;
    interface = "ens18";
  };

  services.qemuGuest.enable = true;

  disko.devices.disk.main.device = "/dev/sda";

  networking.firewall.allowedTCPPorts = [ 22 ];
}
```

Unlike an LXC, a VM sets its own IP. If step 3 showed another interface name, change `ens18` in both places, or the VM won't be reachable after the install.

In [`flake.nix`](../flake.nix), under `nixosConfigurations`. A VM needs the two disko lines that an LXC doesn't:

```nix
<host> = mkServer [
  inputs.disko.nixosModules.disko
  ./nixos/disko-config.nix
  ./machines/server/<host>/configuration.nix
  { custom.server.description = "What this server does"; }
];
```

In the [`justfile`](../justfile), add a recipe and append `<host>` to the `rebuild-all` line:

```just
[group('hosts')]
<host>: (rebuild-host "<host>")
```

## 6. Install

Flakes ignore untracked files, so stage and evaluate first:

```bash
git add machines/server/<host>
nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath
```

Then install. **This wipes the target's disk without asking**, so check the IP:

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#<host> \
  --copy-host-keys \
  nixos@<installer-ip>
```

- **Why not `just install`:** that recipe doesn't pass `--copy-host-keys`. The VM would generate a new host key and fail to decrypt its secrets.
- **From the Mac:** this works as is. `nixos-anywhere` builds on the target when the local machine can't.
- **`just post-install`** isn't needed. It switches a desktop from its `<host>-minimal` install to the full config, and servers have no minimal variant.

The VM reboots into the installed system on its static IP. Check it:

```bash
ssh root@<ip> systemctl --failed
ssh sem@<ip>    # then run `sudo true` to test the password from sops
```

To detach the ISO, open **Hardware** → **CD/DVD Drive** → **Edit** and choose **Do not use any media**.

From here on, deploy with `just <host>`, or see [Deploying from the Mac](new-lxc.md#deploying-from-the-mac).

## 7. Register it everywhere else

Same as [step 7 for an LXC](new-lxc.md#7-register-it-everywhere-else).

## Troubleshooting

| Symptom | Cause and fix |
| :--- | :--- |
| VM drops to the UEFI shell or a boot menu | Secure Boot is on, or the VM uses SeaBIOS. Set the BIOS to OVMF and recreate the EFI disk with **Pre-Enroll keys** off. |
| Installed, but unreachable on `<ip>` | Wrong interface name. Check `ip -br link` in the console, fix the config and install again from the ISO. |
| `sem` has no password, sops fails to decrypt | The host key doesn't match `.sops.yaml`. Root login by SSH key still works. Scan `<ip>`, update `.sops.yaml`, run `sops updatekeys machines/server/<host>/secrets.yaml` and deploy again. |
| disko can't find `/dev/sda` | The disk isn't attached as SCSI. Compare with `lsblk` and fix the VM or `disko.devices.disk.main.device`. |
| `path ... does not exist` during eval | The new files aren't staged. Run `git add`. |
