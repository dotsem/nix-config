{ config, pkgs, lib, ... }: {
  systemd.user.services.dotfiles-setup = {
    description = "Create user directory structures and sync dotfiles via GNU Stow";
    wantedBy = [ "default.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    restartIfChanged = false;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -euo pipefail

      ${if config.custom.isDesktop then ''
        mkdir -p $HOME/Downloads $HOME/Documents $HOME/Desktop $HOME/Music $HOME/Pictures $HOME/Videos
        mkdir -p $HOME/prog/{c,c++,csharp,di,flutter,go,web,java,linux-web-services,php,python,rust,shell,sin}
      '' else ''
        mkdir -p $HOME/.config
        # purge stray desktop symlinks and directories previously linked onto servers
        for stray in "$HOME"/*; do
          if [ -L "$stray" ]; then
            link_target=$(readlink "$stray")
            if [[ "$link_target" == *".dotfiles/wallpapers"* || "$link_target" == *".dotfiles/gtk"* ]]; then
              rm -f "$stray"
            fi
          fi
        done
        rmdir $HOME/Desktop $HOME/Music $HOME/Pictures $HOME/Videos 2>/dev/null || true
      ''}

      # wait for internet connection/dns to resolve github before cloning
      echo "checking network availability..."
      for i in {1..12}; do
        if ${pkgs.getent}/bin/getent ahosts github.com >/dev/null 2>&1; then
          echo "network is online!"
          break
        fi
        echo "waiting for network/dns (attempt $i/12)..."
        sleep 5
      done

      if [ ! -d "$HOME/.dotfiles" ]; then
        echo "cloning dotfiles repository..."
        ${pkgs.git}/bin/git clone "${config.custom.dotfilesUrl}" "$HOME/.dotfiles"
      fi

      mkdir -p $HOME/.config

      cd "$HOME/.dotfiles"

      # The dotfiles repo splits packages into shared/ (every Linux host, WSL
      # included), linux/ (desktops only) and windows/ (never stowed here).
      # The old flat layout, with packages at the repo root, still works.
      if [ -d shared ]; then
        profiles=(shared ${lib.optionalString config.custom.isDesktop "linux"})
      else
        profiles=(.)
      fi

      headless_packages=("bash" "fish" "nvim" "btop" "fastfetch" "lf" "tmux" "git")

      for profile in "''${profiles[@]}"; do
        for pkg_dir in "$profile"/*/; do
          pkg_dir="''${pkg_dir%/}"
          pkg="''${pkg_dir##*/}"
          [[ "$pkg" == .* ]] && continue

          ${lib.optionalString (!config.custom.isDesktop) ''
            # wsl takes all of shared/, but the flat layout mixes desktop packages in
            if [[ ${if config.custom.isWsl then ''"$profile" = "." && '' else ""}" ''${headless_packages[*]} " != *" $pkg "* ]]; then
              echo "Skipping non-headless package: $pkg"
              continue
            fi
          ''}

          # Pre-stow conflict resolution
          while read -r stow_file; do
            rel_path="''${stow_file#"$pkg_dir/"}"
            target="$HOME/$rel_path"

            # prevent deleting files in .dotfiles when target traverses a symlinked parent directory
            # resolve only the parent: resolving the target would follow a dangling link into .dotfiles and skip it
            real_parent=$(realpath -m "$(dirname "$target")" 2>/dev/null || true)
            if [[ "$real_parent" == "$HOME/.dotfiles"* ]]; then
              continue
            fi

            if [ -e "$target" ] || [ -L "$target" ]; then
              if [ -L "$target" ] && [ -e "$target" ]; then
                link_target=$(readlink "$target")
                if [[ "$link_target" == *".dotfiles"* ]]; then
                  continue
                fi
              fi

              # dangling links into .dotfiles are left over from before the profile split
              echo "Removing conflicting target: $target"
              rm -rf "$target"
            fi
          done < <(find "$pkg_dir" -not -name '.gitignore' -not -type d)

          echo "Stowing package: $pkg_dir"

          ignore_pattern=""
          while read -r symlink_file; do
            link_target=$(readlink "$symlink_file")
            if [[ "$link_target" == /* ]]; then
              rel_symlink="''${symlink_file#"$pkg_dir/"}"
              rel_symlink_escaped=$(echo "$rel_symlink" | sed 's/\./\./g')
              ignore_pattern="''${ignore_pattern:+$ignore_pattern|}$rel_symlink_escaped"
            fi
          done < <(find "$pkg_dir" -type l 2>/dev/null || true)

          if [ -n "$ignore_pattern" ]; then
            echo "Ignoring absolute symlinks in $pkg_dir: $ignore_pattern"
            ${pkgs.stow}/bin/stow -v -R --no-folding --ignore="($ignore_pattern)" -d "$profile" -t "$HOME" "$pkg"
          else
            ${pkgs.stow}/bin/stow -v -R --no-folding -d "$profile" -t "$HOME" "$pkg"
          fi
        done
      done

      ${lib.optionalString config.custom.isDesktop ''
        # Ensure Niri's dms/outputs.kdl exists so the config include doesn't crash Niri.
        mkdir -p $HOME/.config/niri/dms
        rm -f $HOME/.config/niri/dms/outputs.kdl
        echo "Creating Niri VM fallback outputs.kdl..."
        cat <<'EOF' > $HOME/.config/niri/dms/outputs.kdl
debug {
    disable-cursor-plane
}
EOF
      ''}
    '';
  };
}
