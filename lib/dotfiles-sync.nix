# Clone the dotfiles repo if missing, then let its own restow.sh stow the given profiles.
# Shared by the Linux systemd service and the darwin launchd agent; the stow logic
# itself lives in the dotfiles repo so non-nix machines use the exact same path.
{ pkgs, url }:
pkgs.writeShellApplication {
  name = "dotfiles-sync";
  # nix bash: macos /bin/bash is 3.2, which trips `set -u` on restow.sh's empty arrays
  runtimeInputs = with pkgs; [ bash git stow coreutils findutils ];
  text = ''
    if [ ! -d "$HOME/.dotfiles" ]; then
      git clone --recurse-submodules "${url}" "$HOME/.dotfiles"
    fi
    exec bash "$HOME/.dotfiles/restow.sh" -f "$@"
  '';
}
