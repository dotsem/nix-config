set dotenv-filename := "hosts.env"
set dotenv-load

# Rebuild and switch a NixOS flake target host
rebuild host ip action="switch":
    nix run nixpkgs#nixos-rebuild -- {{action}} --flake .#{{host}} --target-host root@{{ip}} --use-substitutes

# Evaluate every host config (same check CI runs)
check:
    bash scripts/eval-all.sh

rebuild-all parallel="false":
    #!/usr/bin/env bash
    if [ "{{parallel}}" = "true" ]; then
        just adguard-home & just lobby & just lonely-lodge & just retail-row & just salty-springs & just tailscale & just battle-bus & just greasy-grove & just risky-reels & just the-vault & wait
    else
        just adguard-home
        just lobby
        just lonely-lodge
        just retail-row
        just salty-springs
        just tailscale
        just battle-bus
        just greasy-grove
        just risky-reels
        just the-vault
    fi

# Install NixOS onto a clean target machine using nixos-anywhere
install host ip:
    nix run github:nix-community/nixos-anywhere -- --flake ".#{{host}}" "nixos@{{ip}}" --option ssh-extra-opts "-C"

# Build the Proxmox NixOS LXC template tarball
build-template:
    nix build .#lxc-template -o out

# Automate the deployment of master flake and .envrc files inside ~/prog
setup-dev:
    bash ./scripts/setup-devshells.sh

# Configure Git pre-commit hooks via Lefthook
setup-hooks:
    chmod +x scripts/*.sh scripts/git/*.sh
    git config --unset core.hooksPath 2>/dev/null || true
    lefthook install
    @echo "Lefthook git hooks installed"

# Automatically encrypt all unencrypted SOPS secret files and re-stage if needed
encrypt-secrets:
    bash ./scripts/git/pre-commit-encrypt-secrets.sh

adguard-home target="both":
    #!/usr/bin/env bash
    if [ "{{target}}" = "rv" ]; then
        just rebuild "adguard-home" "$ADGUARD_HOME_IP"
    elif [ "{{target}}" = "zp" ]; then
        just rebuild "adguard-home-zp" "$ADGUARD_HOME_ZP_IP"
    elif [ "{{target}}" = "both" ]; then
        just rebuild "adguard-home" "$ADGUARD_HOME_IP"
        just rebuild "adguard-home-zp" "$ADGUARD_HOME_ZP_IP"
    else
        echo "Invalid target '{{target}}'. Use 'rv', 'zp', or leave empty for both."
        exit 1
    fi
lobby:         (rebuild "lobby"         env_var("LOBBY_IP"))
tailscale:     (rebuild "tailscale"     env_var("TAILSCALE_IP"))
lonely-lodge: (rebuild "lonely-lodge" env_var("LONELY_LODGE_IP"))
retail-row:   (rebuild "retail-row"   env_var("RETAIL_ROW_IP"))
battle-bus target="both":
    #!/usr/bin/env bash
    if [ "{{target}}" = "rv" ]; then
        just rebuild "battle-bus" "$BATTLE_BUS_IP"
    elif [ "{{target}}" = "sd" ]; then
        just rebuild "battle-bus-sd" "$BATTLE_BUS_SD_IP"
    elif [ "{{target}}" = "both" ]; then
        just rebuild "battle-bus" "$BATTLE_BUS_IP"
        just rebuild "battle-bus-sd" "$BATTLE_BUS_SD_IP"
    else
        echo "Invalid target '{{target}}'. Use 'rv', 'sd', or leave empty for both."
        exit 1
    fi
greasy-grove: (rebuild "greasy-grove" env_var("GREASY_GROVE_IP"))
risky-reels:  (rebuild "risky-reels"  env_var("RISKY_REELS_IP"))
salty-springs: (rebuild "salty-springs" env_var("SALTY_SPRINGS_IP"))
the-vault:    (rebuild "the-vault"    env_var("THE_VAULT_IP"))
tilted-towers: (rebuild "tilted-towers" env_var("TILTED_TOWERS_IP"))

# Switch the local mac; nix run also covers the first install, before darwin-rebuild exists
mac:
    sudo nix --extra-experimental-features "nix-command flakes" run github:nix-darwin/nix-darwin/master#darwin-rebuild -- switch --flake .#macNbolognaise

# Prepare target configuration for initial fast bootstrap (essential apps only)
bootstrap-prep:
    ./scripts/toggle-profile.sh disable

# Perform post-install over SSH (enables full profile and rebuilds target host)
post-install host ip:
    ./scripts/toggle-profile.sh enable
    nix run nixpkgs#nixos-rebuild -- switch --flake .#{{host}} --target-host sem@{{ip}} --ask-sudo-password --use-substitutes

# Perform post-install locally (enables full profile and rebuilds local host)
post-install-local host:
    ./scripts/toggle-profile.sh enable
    sudo nixos-rebuild switch --flake .#{{host}}


