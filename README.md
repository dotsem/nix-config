# NixOS System Configuration

This is my personal config for my workstations (work in progress) and my homelab running Proxmox with NixOS VMs & LXCs.

## Architecture & Tech Stack

This repository uses NixOS 26.05 and the following declarative tools:

* **Nix Flakes**: Hermetic dependency locking and modular output definitions.
* **SOPS (`sops-nix`)**: Age-based secret encryption for system credentials and environment configuration.
* **Disko**: Declarative disk partitioning and filesystem formatting.
* **Just**: Command execution runner for system rebuilds, deployment automation, and devshell provisioning.
* **Direnv**: Automatic directory-based development shell loading via Flake targets.
* **Docker & Docker Compose**: Container orchestration for application workloads and telemetry infrastructure.
* **`ntfy-sh` & Gatus**: Real-time push notification server and automated endpoint health monitoring.

## Repository Layout

```
.
├── common/                # Shared by macOS and Linux
│   ├── core/              # Every host: shell, nix settings, baseline packages, sops tools
│   └── desktop/           # Every desktop: GUI app list (apps.nix), CLI tools, fonts
├── darwin/                # macOS only: Homebrew, system defaults, launchd agents
├── devshell/              # Language-specific devshell configurations
│   └── flake.nix          # Flake outputs for Rust, Go, Python, Web, Flutter, C/C++, C#, Java, PHP
├── docker/                # Multi-container orchestration configurations
│   └── logging/           # Central Grafana, Loki, and Prometheus telemetry stack
├── lib/                   # Infrastructure configuration helpers
│   └── hosts.nix          # Static IP definitions and network topology mappings
├── machines/              # Host-specific configurations
│   ├── desktop/           # Workstation and laptop host configurations (nasaPC, toasterBTW, macNbolognaise)
│   └── server/            # LXC and VM server configurations (adguard-home, lonely-lodge, retail-row, tailscale)
├── nixos/                 # Linux only
│   ├── core/              # Every Linux host: users, SSH, firewall, boot, locale
│   ├── desktop/           # Graphical environments, audio, virtualization, Linux-only apps
│   ├── server/            # Hardened baseline, security profiles, monitoring agents
│   └── disko-config.nix   # Declarative disk partition layouts
├── scripts/               # Operational automation scripts (devshell setup, git hooks)
│   └── env-catcher/       # Secret & .env discovery and backup utility ([README](scripts/env-catcher/README.md))
├── flake.nix              # Main flake entrypoint defining nixosConfigurations
└── .sops.yaml             # SOPS recipient key mapping and encryption scope rules
```

## Package Distribution

| Packages from | Mac | Linux desktops | Servers |
| :--- | :---: | :---: | :---: |
| **Common** | | | |
| `common/core`: git, vim, tmux, sops | ✅ | ✅ | ✅ |
| `common/desktop`: CLI tools, fonts, GUI apps | ✅ | ✅ | |
| **Target specific** | | | |
| `darwin`: Mac-only casks | ✅ | | |
| `nixos/core`: hardware and network tools | | ✅ | ✅ |
| `nixos/desktop`: Wayland tools, Linux-only apps | | ✅ | |
| `nixos/server`: security scanners | | | ✅ |

To add a package, pick the row whose checkmarks match the hosts that need it.

- **GUI apps** are listed once in `common/desktop/apps.nix`. Linux installs the `nix` package; the Mac installs the `cask`, or the `nix` package if there is no cask.
- **Heavy apps** (`full = true`, plus the `fullProfile` list in `nixos/desktop/packages/apps.nix`) are left out of the `<host>-minimal` outputs.
- **Single-host packages** go in that host's directory under `machines/`.
- **`tilted-towers`** picks its modules by hand, so it doesn't get everything in the Servers column.

## Host Matrix

| Host Name | Target Type | Static IP | Purpose & Specifications | Configuration Path |
| :--- | :--- | :--- | :--- | :--- |
| **nasaPC** | Desktop | Dynamic (DHCP) | High-performance workstation. NVIDIA proprietary drivers, Steam, GameMode optimizations. | `machines/desktop/nasaPC` |
| **toasterBTW** | Workstation | Dynamic (DHCP) | Mobile laptop setup. TLP power management, Intel/NVIDIA hybrid graphics (PRIME offloading), thermald. | `machines/desktop/toasterBTW` |
| **macNbolognaise** | MacBook (nix-darwin) | Dynamic (DHCP) | Apple Silicon laptop. CLI tools and app list shared with the Linux desktops through `common/desktop`, GUI apps as Homebrew casks via nix-homebrew. Switch locally with `just mac`. | `machines/desktop/macNbolognaise` |
| **adguard-home** | Server (LXC) | `192.168.10.100` | Primary DNS resolution and ad-blocking server (on rebootvan). | `machines/server/adguard-home` |
| **adguard-home-zp** | Server (LXC) | `192.168.10.150` | Secondary DNS resolution and ad-blocking server (on zeropoint). | `machines/server/adguard-home` |
| **lobby** | Server (LXC) | `192.168.10.101` | Central homelab gateway dashboard (Homepage), Gatus status monitoring, ntfy push notification server, and Healthchecks.io heartbeat ping. | `machines/server/lobby` |
| **retail-row** | Server (VM) | `192.168.10.102` | Production application server hosting GoStrategy and World Wide Bulb with Nginx reverse proxy. | `machines/server/retail-row` |
| **salty-springs** | Server (VM) | `192.168.10.107` | Staging application server for GoStrategy and World Wide Bulb. | `machines/server/salty-springs` |
| **lonely-lodge** | Server (LXC) | `192.168.10.103` | Telemetry & log aggregation node running Docker-managed Grafana, Loki, and Prometheus (logs shipped by Alloy on every server). | `machines/server/lonely-lodge` |
| **battle-bus** | Server (LXC) | `192.168.10.104` | Primary Edge Ingress Gateway with Nginx reverse proxy and Cloudflare Tunnel (on rebootvan). | `machines/server/battle-bus` |
| **battle-bus-sd** | Server (LXC) | `192.168.10.154` | Secondary Edge Ingress Gateway with Nginx reverse proxy and Cloudflare Tunnel (on supplydrop). | `machines/server/battle-bus` |
| **greasy-grove** | Server (LXC) | `192.168.10.105` | Kitchen, inventory & pantry logistics server hosting Homebox and KitchenOwl. | `machines/server/greasy-grove` |
| **risky-reels** | Server (LXC) | `192.168.10.106` | Jellyfin media streaming server with VA-API hardware transcoding (on supplydrop). | `machines/server/risky-reels` |
| **the-vault** | Server (LXC) | `192.168.10.109` | PrivateBin zero-knowledge, burn-after-reading secret sharing at `privatebin.dotsem.be`. | `machines/server/the-vault` |
| **tilted-towers** | Server (VM) | `192.168.10.112` | Isolated AI agent host: per-agent users with optional GitHub App identities, T3 Code + Codex, rootless podman, tailnet-only access, egress limited to the internet and greasy-grove. Imports only selected modules from `common/core`, `nixos/core` and `nixos/server`. | `machines/server/tilted-towers` |
| **tailscale** | Server (LXC) | `192.168.10.110` | Secure remote access subnet router and exit node. | `machines/server/tailscale` |

## Getting Started & Workflows

### Operational Environment Prerequisites

Ensure the following runtimes and tools are installed on your control node:

* Nix with Flakes enabled (`nix-command` and `flakes` experimental features)
* `just` command runner
* `sops` and `age` CLI tools for secret management

### Initial Repository Setup & DevShell Provisioning

After cloning the repository, initialize the local environment and activate Git pre-commit hooks:

```bash
# Set up Git pre-commit hooks via Lefthook
just setup-hooks

# Or provision localized language devshells inside ~/prog and configure hooks simultaneously
just setup-dev
```

> [!IMPORTANT]
> Git does not run repository-tracked hooks automatically after cloning. You must run `just setup-hooks` once per cloned instance to activate automatic secret encryption via Lefthook.

### Secret Management & Pre-commit Hooks

SOPS secret files (`machines/**/secrets.yaml`) are automatically protected by Lefthook pre-commit hooks:

* **Automatic Pre-commit Encryption**: When committing changes, Lefthook detects any unencrypted secret files matching `.sops.yaml` creation rules or `*secrets*.{yaml,yml,json,env}`, encrypts them in place using `sops -e -i`, and re-stages them.
* **Commit Security Guard**: Commits are automatically blocked if any plaintext secret cannot be encrypted or if required recipient keys are missing.
* **Manual Commands**:
  ```bash
  # Encrypt all unencrypted secret files across the repository
  just encrypt-secrets

  # Manually configure/re-link Git hooks
  just setup-hooks
  ```

### Target Rebuilds & Deployments

`just rebuild` reads host IPs straight from `lib/hosts.nix`. Run `just` to list every recipe:

```bash
# Rebuild specific server targets
just adguard-home     # both nodes, one after the other
just adguard-home-zp  # a single node
just lobby
just lonely-lodge
just retail-row
just tailscale

# Rebuild all server targets in parallel, or one at a time
just rebuild-all
just rebuild-all --jobs 1

# Same in tmux, with all logs tiled on one screen or a window per target;
# detach with ctrl-b d and the deploys keep running
just rebuild-all --panes
just rebuild-all --tmux

# Rebuild any host, optionally with another action or IP
just rebuild <host>
just rebuild <host> --action boot --ip <target-ip>

# Rebuild several hosts in parallel; also takes --jobs, --panes and --tmux
just rebuild <host> <host> <host>
```

On an ARM machine (the Mac) the server builds its own closure. The deploy stops if the server would have to compile packages with less than 4 GB memory free, or any package nixpkgs marks as a heavy build; add `--force` to any deploy recipe to deploy anyway.

To let the CI of a project deploy to a server, see [Add a new deployment](docs/new-deployment.md).

### Initial Node Installation (Bootstrap)

To deploy NixOS onto a target machine over SSH using `nixos-anywhere`:

1. **Execute remote installation**. Desktops have a `<host>-minimal` output without the heavy apps, for a faster first install:
   ```bash
   just install <host>-minimal <target-ip>   # desktop
   just install <host> <target-ip>           # server
   ```

2. **Switch a desktop to its full configuration**:
   * Remote targets:
     ```bash
     just post-install <host> <target-ip>
     ```
   * Local host:
     ```bash
     just post-install-local <host>
     ```

### macOS Bootstrap (nix-darwin)

1. Install Nix with the official installer from nixos.org.
2. Switch, borrowing `just` from nixpkgs since nothing is installed yet:
   ```bash
   nix --extra-experimental-features "nix-command flakes" shell nixpkgs#just -c just mac
   ```

Flakes are enabled by the config itself after the first switch. Homebrew is installed by nix-homebrew; a hand-installed brew is adopted via `autoMigrate`.

### Environment Variable & Secret Backup (`env-catcher`)

The repository includes a Go utility under [`scripts/env-catcher/`](scripts/env-catcher/README.md) to discover, aggregate, and back up uncommitted environment configuration files (`.env`, `.env.*`, `*.env`) with strict `0600` permissions into a directory or `.tar.gz` archive.

```bash
# Preview discoverable uncommitted .env files
go run ./scripts/env-catcher/cmd/env-catcher -dry-run -scan ~/prog -dest ~/backups/envs

# Archive uncommitted .env files directly into a tarball
go run ./scripts/env-catcher/cmd/env-catcher -scan ~/prog -archive ~/backups/envs.tar.gz
```

For complete documentation on CLI options, pruning behaviors, and disambiguation routines, see the [env-catcher README](scripts/env-catcher/README.md).

## Why NixOS?

No need to document anything (or almost) in a Google Doc. The whole system is declared and reproducible. 
I can spin up the same system on a new machine with the same configuration and it will be identical to the old one.
It also gives an easy centralized way of configuring servers, without ever forgetting what you exactly configured.
It is also incredibly powerful in the age of AI to find bugs, improve my system and find new ways to use it.