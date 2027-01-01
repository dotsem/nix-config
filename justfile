set minimum-version := "1.56.0"

[default]
[private]
list:
    @just --list

# Rebuild one or more NixOS hosts, several in parallel; --jobs, --tmux and --panes work as in rebuild-all, --force skips the compile check
[arg('action', long, pattern='switch|boot|test|build|dry-activate')]
[arg('force', long, value='--force')]
[arg('ip', long)]
[arg('jobs', long)]
[arg('panes', long, value='--panes')]
[arg('tmux', long, value='--tmux')]
[group('deploy')]
rebuild action="switch" force="" ip="" jobs="0" panes="" tmux="" +hosts:
    {{ if hosts =~ '(^| )(switch|boot|test|build|dry-activate)( |$)' { error("pass the action as --action <action>") } else { "" } }}
    {{ if ip != "" { if hosts =~ ' ' { error("--ip only works with a single host") } else { "" } } else { "" } }}
    @{{ if hosts + tmux + panes =~ ' |--' { "bash scripts/rebuild-all.sh " + force + " " + tmux + " " + panes + " --jobs " + jobs + " --recipe 'rebuild --action " + action + (if ip != "" { " --ip " + ip } else { "" }) + "' " + hosts } else { "just rebuild-host " + force + (if ip != "" { " --ip " + ip } else { "" }) + " " + hosts + " " + action } }}

# an arm machine can't build x86 closures, so there the server builds its own, after a check that it has the memory for it
[arg('action', pattern='switch|boot|test|build|dry-activate')]
[arg('force', long, value='true')]
[arg('ip', long)]
[private]
rebuild-host host action="switch" force="" ip=shell('nix eval --raw --file lib/hosts.nix "$1"', host + ".ip"):
    {{ if force == "true" { "" } else if arch() == "aarch64" { "bash scripts/check-remote-build.sh " + host + " " + ip } else { "" } }}
    nix run nixpkgs#nixos-rebuild -- {{ action }} --flake .#{{ host }} --target-host root@{{ ip }} {{ if arch() == "aarch64" { "--build-host root@" + ip } else { "" } }} --use-substitutes

# Rebuild every server in parallel; --jobs 1 runs them one by one, --tmux gives each its own window, --panes tiles them on one screen
[arg('force', long, value='--force')]
[arg('jobs', long)]
[arg('panes', long, value='--panes')]
[arg('tmux', long, value='--tmux')]
[group('deploy')]
rebuild-all force="" tmux="" panes="" jobs="0":
    @bash scripts/rebuild-all.sh {{ force }} {{ tmux }} {{ panes }} --jobs {{ jobs }} adguard-home battle-bus greasy-grove lobby lonely-lodge retail-row risky-reels salty-springs tailscale the-vault tilted-towers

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
[arg('force', long, value='true')]
[group('hosts')]
adguard-home force="": (adguard-home-rv force) (adguard-home-zp force)

[arg('force', long, value='true')]
[group('hosts')]
adguard-home-rv force="": (rebuild-host "adguard-home" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
adguard-home-zp force="": (rebuild-host "adguard-home-zp" "switch" force)

# Rebuild both battle-bus nodes
[arg('force', long, value='true')]
[group('hosts')]
battle-bus force="": (battle-bus-rv force) (battle-bus-sd force)

[arg('force', long, value='true')]
[group('hosts')]
battle-bus-rv force="": (rebuild-host "battle-bus" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
battle-bus-sd force="": (rebuild-host "battle-bus-sd" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
greasy-grove force="": (rebuild-host "greasy-grove" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
lobby force="": (rebuild-host "lobby" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
lonely-lodge force="": (rebuild-host "lonely-lodge" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
retail-row force="": (rebuild-host "retail-row" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
risky-reels force="": (rebuild-host "risky-reels" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
salty-springs force="": (rebuild-host "salty-springs" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
tailscale force="": (rebuild-host "tailscale" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
the-vault force="": (rebuild-host "the-vault" "switch" force)

[arg('force', long, value='true')]
[group('hosts')]
tilted-towers force="": (rebuild-host "tilted-towers" "switch" force)

# Install NixOS onto a clean target machine using nixos-anywhere; desktops install faster as <host>-minimal
[confirm("This wipes the target's disk. Continue? [y/N]")]
[group('bootstrap')]
install host ip:
    nix run github:nix-community/nixos-anywhere -- --flake ".#{{ host }}" "nixos@{{ ip }}" --option ssh-extra-opts "-C"

# Perform post-install over SSH (switches a <host>-minimal install to the full config)
[group('bootstrap')]
post-install host ip:
    nix run nixpkgs#nixos-rebuild -- switch --flake .#{{ host }} --target-host sem@{{ ip }} --ask-sudo-password --use-substitutes

# Perform post-install locally (switches a <host>-minimal install to the full config)
[group('bootstrap')]
[linux]
post-install-local host:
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
