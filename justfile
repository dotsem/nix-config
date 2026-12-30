set minimum-version := "1.56.0"

[default]
[private]
list:
    @just --list

# Rebuild a NixOS host; the IP comes from lib/hosts.nix unless --ip is given
[arg('action', pattern='switch|boot|test|build|dry-activate')]
[arg('ip', long)]
[group('deploy')]
rebuild host action="switch" ip=shell('nix eval --raw --file lib/hosts.nix "$1"', host + ".ip"):
    nix run nixpkgs#nixos-rebuild -- {{ action }} --flake .#{{ host }} --target-host root@{{ ip }} --use-substitutes

# Rebuild every server in parallel; `just --jobs 1 rebuild-all` runs them one by one
[group('deploy')]
[parallel]
rebuild-all: adguard-home battle-bus greasy-grove lobby lonely-lodge retail-row risky-reels salty-springs tailscale the-vault tilted-towers

# Switch the local mac; nix run also covers the first install, before darwin-rebuild exists
[group('deploy')]
[macos]
mac:
    sudo nix --extra-experimental-features "nix-command flakes" run github:nix-darwin/nix-darwin/master#darwin-rebuild -- switch --flake .#macNbolognaise

# activation never upgrades installed casks, and the running omniwm stays on the old version until restarted

# Upgrade OmniWM to the latest cask and restart it
[group('deploy')]
[macos]
mac-upgrade:
    brew upgrade --cask omniwm
    launchctl kickstart -k gui/$(id -u)/org.nixos.omniwm

# pairs stay sequential so a bad config stops before it reaches the second node

# Rebuild both AdGuard nodes
[group('hosts')]
adguard-home: adguard-home-rv adguard-home-zp

[group('hosts')]
adguard-home-rv: (rebuild "adguard-home")

[group('hosts')]
adguard-home-zp: (rebuild "adguard-home-zp")

# Rebuild both battle-bus nodes
[group('hosts')]
battle-bus: battle-bus-rv battle-bus-sd

[group('hosts')]
battle-bus-rv: (rebuild "battle-bus")

[group('hosts')]
battle-bus-sd: (rebuild "battle-bus-sd")

[group('hosts')]
greasy-grove: (rebuild "greasy-grove")

[group('hosts')]
lobby: (rebuild "lobby")

[group('hosts')]
lonely-lodge: (rebuild "lonely-lodge")

[group('hosts')]
retail-row: (rebuild "retail-row")

[group('hosts')]
risky-reels: (rebuild "risky-reels")

[group('hosts')]
salty-springs: (rebuild "salty-springs")

[group('hosts')]
tailscale: (rebuild "tailscale")

[group('hosts')]
the-vault: (rebuild "the-vault")

[group('hosts')]
tilted-towers: (rebuild "tilted-towers")

# Prepare target configuration for initial fast bootstrap (essential apps only)
[group('bootstrap')]
bootstrap-prep:
    ./scripts/toggle-profile.sh disable

# Install NixOS onto a clean target machine using nixos-anywhere
[confirm("This wipes the target's disk. Continue? [y/N]")]
[group('bootstrap')]
install host ip:
    nix run github:nix-community/nixos-anywhere -- --flake ".#{{ host }}" "nixos@{{ ip }}" --option ssh-extra-opts "-C"

# Perform post-install over SSH (enables full profile and rebuilds target host)
[group('bootstrap')]
post-install host ip:
    ./scripts/toggle-profile.sh enable
    nix run nixpkgs#nixos-rebuild -- switch --flake .#{{ host }} --target-host sem@{{ ip }} --ask-sudo-password --use-substitutes

# Perform post-install locally (enables full profile and rebuilds local host)
[group('bootstrap')]
[linux]
post-install-local host:
    ./scripts/toggle-profile.sh enable
    sudo nixos-rebuild switch --flake .#{{ host }}

# Build the Proxmox NixOS LXC template tarball
[group('bootstrap')]
build-template:
    nix build .#lxc-template -o out

# Evaluate every host config (same check CI runs)
[group('dev')]
check:
    bash scripts/eval-all.sh

# Automate the deployment of master flake and .envrc files inside ~/prog
[group('dev')]
setup-dev:
    bash ./scripts/setup-devshells.sh

# Configure Git pre-commit hooks via Lefthook
[group('dev')]
setup-hooks:
    chmod +x scripts/*.sh scripts/git/*.sh
    git config --unset core.hooksPath 2>/dev/null || true
    lefthook install
    @echo "Lefthook git hooks installed"

# Automatically encrypt all unencrypted SOPS secret files and re-stage if needed
[group('dev')]
encrypt-secrets:
    bash ./scripts/git/pre-commit-encrypt-secrets.sh

[group('dev')]
mkpasswd:
    nix run nixpkgs#mkpasswd -- -m sha-512
