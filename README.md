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
├── common/                # Shared NixOS modules
│   ├── core/              # Global baseline (user accounts, shell settings, SSH keys, boot settings)
│   ├── desktop/           # Graphical environments, audio, display managers, virtualization
│   ├── server/            # Hardened baseline, security profiles, monitoring agents
│   ├── packages/          # System-wide package definitions and profile toggle states
│   └── disko-config.nix   # Declarative disk partition layouts
├── devshell/              # Language-specific devshell configurations
│   └── flake.nix          # Flake outputs for Rust, Go, Python, Web, Flutter, C/C++, C#, Java, PHP
├── docker/                # Multi-container orchestration configurations
│   └── logging/           # Central Grafana, Loki, and Prometheus telemetry stack
├── lib/                   # Infrastructure configuration helpers
│   └── hosts.nix          # Static IP definitions and network topology mappings
├── machines/              # Host-specific configurations
│   ├── desktop/           # Workstation and laptop host configurations (nasaPC, toasterBTW)
│   └── server/            # LXC and VM server configurations (adguard-home, lonely-lodge, retail-row, tailscale)
├── scripts/               # Operational automation scripts (devshell setup, profile toggle, git hooks)
│   └── env-catcher/       # Secret & .env discovery and backup utility ([README](scripts/env-catcher/README.md))
├── flake.nix              # Main flake entrypoint defining nixosConfigurations
├── hosts.env              # Environment variable bridge for Just runner recipes
└── .sops.yaml             # SOPS recipient key mapping and encryption scope rules
```

## Host Matrix

| Host Name | Target Type | Static IP | Purpose & Specifications | Configuration Path |
| :--- | :--- | :--- | :--- | :--- |
| **nasaPC** | Desktop | Dynamic (DHCP) | High-performance workstation. NVIDIA proprietary drivers, Steam, GameMode optimizations. | `machines/desktop/nasaPC` |
| **toasterBTW** | Workstation | Dynamic (DHCP) | Mobile laptop setup. TLP power management, Intel/NVIDIA hybrid graphics (PRIME offloading), thermald. | `machines/desktop/toasterBTW` |
| **macNbolognaise** | MacBook (nix-darwin) | Dynamic (DHCP) | Apple Silicon laptop. Shared CLI package lists from `lib/packages`, GUI apps as Homebrew casks via nix-homebrew. Switch locally with `just mac`. | `machines/darwin/macNbolognaise` |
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
| **tilted-towers** | Server (VM) | `192.168.10.112` | Isolated AI agent host: per-agent users, T3 Code + Codex, rootless podman, tailnet-only access, egress limited to the internet and greasy-grove. Does not use `common/core` or `common/server`. | `machines/server/tilted-towers` |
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
> Git does not run repository-tracked hooks automatically after cloning. You must run `just setup-hooks` once per cloned instance to activate automatic secret encryption and host verification guards via Lefthook.

### Secret Management & Pre-commit Hooks

SOPS secret files (`machines/**/secrets.yaml`) are automatically protected by Lefthook pre-commit hooks:

* **Automatic Pre-commit Encryption**: When committing changes, Lefthook detects any unencrypted secret files matching `.sops.yaml` creation rules or `*secrets*.{yaml,yml,json,env}`, encrypts them in place using `sops -e -i`, and re-stages them.
* **Commit Security Guard**: Commits are automatically blocked if any plaintext secret cannot be encrypted or if required recipient keys are missing.
* **Manual Commands**:
  ```bash
  # Encrypt all unencrypted secret files across the repository
  just encrypt-secrets

  # Verify all secret files are safely encrypted
  just check-secrets

  # Manually configure/re-link Git hooks
  just setup-hooks
  ```

### Target Rebuilds & Deployments

Host IPs are declared in `lib/hosts.nix` and bridged via `hosts.env`. Execute remote rebuilds through `just`:

```bash
# Rebuild specific server targets
just adguard-home
just lobby
just lonely-lodge
just retail-row
just tailscale

# Rebuild all server targets sequentially or in parallel
just rebuild-all
just rebuild-all --parallel

# Rebuild a custom target host
just rebuild <host> <target-ip>
```

### Initial Node Installation (Bootstrap)

To deploy NixOS onto a target machine over SSH using `nixos-anywhere`:

1. **Disable heavy desktop profiles for fast bootstrapping**:
   ```bash
   just bootstrap-prep
   ```

2. **Execute remote installation**:
   ```bash
   just install <host> <target-ip>
   ```

3. **Activate full package profile & finalize deployment**:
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
### Application deployment account migration

On salty-springs (staging) and retail-row (production), World Wide Bulb uses
`deploy-wwb` and GoStrategy uses `deploy-gostrategy`. Each existing environment
key authenticates its own app. SSH file transfers and remote shell commands run
inside that account's permissions. Each account owns a rootless Docker daemon
that starts at boot. Its images, volumes, registry login and networks are separate.

1. Pause CI and migrate staging first. In each app's deployment environment set
   the SSH username (WWB uses `SSH_USER`) and deployment directory (WWB uses
   `DEPLOY_PATH`) to the matching account and a path such as
   `/home/deploy-wwb/app`. Keep the matching environment's SSH private key.
2. Before switching traffic, inventory mounts, credentials and current image
   versions on the old daemon. Quiesce writes and take an application-consistent
   backup. Stop the old stack to release its ports, retaining volumes for rollback.
3. Restore only that app's files into its private home and restore named volumes
   through its new daemon. Check ownership from inside the container because
   rootless Docker maps container UIDs. Update absolute bind paths and registry
   credentials. Preserve Compose project names where volume names depend on them.
4. In every remote shell that invokes Docker, including noninteractive workflows,
   run `export DOCKER_HOST="unix:///run/user/$(id -u)/docker.sock"` first.
   Run the usual Compose pull, up, status, logs and cleanup commands as the app
   user. Confirm ingress, data, restart persistence and logs before enabling CI.
   Rootless containers default to journald and ship through Alloy's journal input.
   Check dashboards that previously selected rootful Docker container labels.
5. For rollback, stop the rootless stack, reconcile any writes since cutover,
   and have an operator restart the retained stack on the system daemon.
