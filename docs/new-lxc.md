# Set up a new LXC

From nothing to a monitored NixOS container on Proxmox. For a VM, see [new-vm.md](new-vm.md).

Use an LXC by default. Pick a VM when the workload needs its own kernel, kernel modules, auditd or fail2ban, or stronger isolation than a shared kernel gives.

The order matters: the container has to boot once from the template before you can encrypt its secrets, because its SSH host key is also its sops key.

Placeholders used below:

| Placeholder | Meaning                                                                       |
| :---------- | :---------------------------------------------------------------------------- |
| `<host>`  | host name, e.g. `the-vault`                                                 |
| `<ip>`    | free address in `192.168.10.0/24`, see [`lib/hosts.nix`](../lib/hosts.nix) |

## Before you start

- **Private key** for one of the root keys in [`common/core/users.nix`](../common/core/users.nix). Password login over SSH is off.
- **Your sops key**, so you can edit secrets again later. On the Mac it comes from the Keychain through `SOPS_AGE_KEY_CMD`.
- **An `x86_64-linux` builder.** `just build-template` and `just rebuild` build on the machine you run them from. See [Deploying from the Mac](#deploying-from-the-mac).

## 1. Reserve the name and IP

Add the host to [`lib/hosts.nix`](../lib/hosts.nix):

```nix
<host> = { ip = "<ip>"; domain = "<host>.home"; prefixLength = 24; gateway = "192.168.10.1"; };
```

`just rebuild` reads the IP from here, and AdGuard generates the `<host>.home` DNS record from it.

## 2. Build and upload the template

Skip this if the node already has a template.

```bash
just build-template
```

In Proxmox, open the node's `local` storage → **CT Templates** → **Upload**, and pick the `.tar.xz` from `out/tarball/`.

## 3. Create the container

In Proxmox, click **Create CT**. Leave anything not listed at its default.

| Tab      | Setting                | Value                                 |
| :------- | :--------------------- | :------------------------------------ |
| General  | CT ID                  | any free ID                           |
|          | Hostname               | `<host>`                            |
|          | Unprivileged container | on                                    |
|          | Nesting                | on, systemd needs it                  |
|          | Password               | anything, SSH only accepts keys       |
| Template | Template               | the uploaded NixOS tarball            |
| Disks    | Disk size              | 8 GiB, more with Docker               |
| CPU      | Cores                  | 2                                     |
| Memory   | Memory / Swap          | 512 / 512 MiB                        |
| Network  | Bridge                 | `vmbr0`                             |
|          | IPv4                   | Static, `<ip>/24`                   |
|          | Gateway (IPv4)         | `192.168.10.1`                      |
| DNS      |                        | leave empty, Nix sets the DNS servers |

After creating it, set **Options** → **Start at boot** to on, then start the container.

- **Networking belongs to Proxmox**, not Nix. Set the same IP here as in `lib/hosts.nix`; nothing checks that they match.
- **Docker:** also turn on **Options** → **Features** → **keyctl**. Images fill an 8 GiB root quickly, so consider a separate mount point like `lonely-lodge` has.
- **Tailscale and GPU transcoding** need a device added under **Resources** → **Add** → **Device Passthrough**: `/dev/net/tun` or `/dev/dri/renderD128`.
- **Create every container from the template.** Cloning one that has already booted copies its host key, so both could decrypt each other's secrets.

Check that you can log in:

```bash
ssh root@<ip>
```

## 4. Add the secrets

Get the container's age public key:

```bash
ssh-keyscan -t ed25519 <ip> | nix run nixpkgs#ssh-to-age
```

Add it to [`.sops.yaml`](../.sops.yaml), once under `keys` and once as a rule:

```yaml
keys:
  - &server_<name> "age1..."

creation_rules:
  - path_regex: machines/server/<host>/secrets\.yaml$
    key_groups:
      - age:
          - *user_sem
          - *user_bitwarden
          - *server_<name>
```

Generate the password hash for `sem`, then create the file:

```bash
just mkpasswd
mkdir -p machines/server/<host>
sops machines/server/<host>/secrets.yaml
```

Replace the example content with the full hash, not the plaintext password:

```yaml
sem_password: $6$...
```

`sem_password` is mandatory: [`common/server/sops.nix`](../common/server/sops.nix) reads it on every server that imports `common/server`.

## 5. Write the configuration

`machines/server/<host>/configuration.nix`:

```nix
{ modulesPath, ... }:
{
  imports = [
    (modulesPath + "/virtualisation/proxmox-lxc.nix")
    ../../../common/core/default.nix
    ../../../common/server/default.nix
  ];

  # NixOS requires a root filesystem; Proxmox provides the real one
  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  networking.hostName = "<host>";

  sops.defaultSopsFile = ./secrets.yaml;

  networking.firewall.allowedTCPPorts = [ 22 ];
}
```

Put each service in its own file next to it and import that, like `the-vault/privatebin.nix`.

In [`flake.nix`](../flake.nix), under `nixosConfigurations`:

```nix
<host> = mkServer [
  ./machines/server/<host>/configuration.nix
  { custom.server.description = "What this server does"; }
];
```

In the [`justfile`](../justfile), add a recipe and append `<host>` to the `rebuild-all` line:

```just
[group('hosts')]
<host>: (rebuild "<host>")
```

## 6. Deploy

Flakes ignore untracked files, so stage first:

```bash
git add machines/server/<host>
nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath
just <host>
```

Check the result:

```bash
ssh root@<ip> systemctl --failed
ssh sem@<ip>    # then run `sudo true` to test the password from sops
```

## 7. Register it everywhere else

| File                                                                                                                           | What to add                                    | Then run              |
| :----------------------------------------------------------------------------------------------------------------------------- | :--------------------------------------------- | :-------------------- |
| [`lib/hosts.nix`](../lib/hosts.nix)                                                                                           | done in step 1; publishes `<host>.home`      | `just adguard-home` |
| [`docker/logging/prometheus.yml`](../docker/logging/prometheus.yml)                                                           | `"<host>.home:9100"` under `node-exporter` | `just lonely-lodge` |
| [`.github/workflows/vuln-scan.yml`](../.github/workflows/vuln-scan.yml)                                                       | `<host>` in the `scan` job's host matrix   |                       |
| [`README.md`](../README.md)                                                                                                   | a row in the Host Matrix                       |                       |
| [`gatus.nix`](../machines/server/lobby/gatus.nix), [`homepage-services.nix`](../machines/server/lobby/homepage-services.nix) | optional: health check and dashboard tile      | `just lobby`        |
| [`battle-bus/nginx.nix`](../machines/server/battle-bus/nginx.nix)                                                             | only if it must be reachable from the internet | `just battle-bus`   |

**Add it to the backup job.** This lives in Proxmox, not in this repo, so nothing warns you if you forget: **Datacenter** → **Backup** → select the job → **Edit** → tick the new ID. A job with selection mode **All** already includes it.

- **Extra mount points on an LXC** are skipped unless **Backup** is ticked on the mount point itself, under **Resources**.
- **Run the job once** and check that the new ID shows up in the backup storage.

Logs need no registration: Alloy ships them to Loki from every host that imports `common/server`.

## Deploying from the Mac

The Mac can't build `x86_64-linux` closures without a Linux builder. Let the target build its own instead:

```bash
nix run nixpkgs#nixos-rebuild -- switch --flake .#<host> \
  --target-host root@<ip> --build-host root@<ip> --use-substitutes
```

This doesn't work for the template, since there is no target yet. Build that on a Linux machine.

## Troubleshooting

| Symptom                                   | Cause and fix                                                                                                                                   |
| :---------------------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------- |
| `path ... does not exist` during eval   | The new files aren't staged. Run `git add`.                                                                                                   |
| sops fails to decrypt during activation   | The key in `.sops.yaml` isn't this container's key. Correct it, run `sops updatekeys machines/server/<host>/secrets.yaml` and deploy again. |
| Same error after recreating the container | It has a new host key. Repeat the key part of step 4, then run `sops updatekeys`.                                                             |
| SSH warns that the host key changed       | Expected after recreating the container: `ssh-keygen -R <ip>`                                                                                 |
| `just <host>` can't connect             | The IP in Proxmox differs from the one in `lib/hosts.nix`.                                                                                    |
| Blank Proxmox console                     | Press Enter, or set **Options** → **Console mode** to `/dev/console` and restart the container.                                  |
