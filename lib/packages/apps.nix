# GUI apps for every workstation, one entry per app across NixOS and darwin.
#   nix:  the package on NixOS, and on darwin when there is no cask
#   cask: the homebrew cask on darwin (casks keep spotlight and macos permission prompts working)
#   full: only with custom.desktop.fullProfile.enable
# Platform-specific apps stay in common/packages/desktop.nix and common/darwin/homebrew.nix.
{ pkgs, inputs, fullProfile }:
builtins.filter (app: fullProfile || !(app.full or false)) [
  { nix = pkgs.brave; cask = "brave-browser"; }
  { nix = inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default; cask = "zen"; }
  # the homebrew cask is disabled upstream
  { nix = pkgs.alacritty; }
  { nix = pkgs.vscode; cask = "visual-studio-code"; }
  { nix = pkgs.zed-editor; cask = "zed"; }
  { nix = pkgs.bitwarden-desktop; cask = "bitwarden"; }
  { nix = pkgs.spotify; cask = "spotify"; }
  { nix = pkgs.zap; cask = "zap"; }

  { nix = pkgs.firefox; cask = "firefox"; full = true; }
  { nix = pkgs.google-chrome; cask = "google-chrome"; full = true; }
  # discord: vesktop on linux, the official client on macos
  { nix = pkgs.vesktop; cask = "discord"; full = true; }
  { nix = pkgs.vlc; cask = "vlc"; full = true; }
  { nix = pkgs.obs-studio; cask = "obs"; full = true; }
  { nix = pkgs.rawtherapee; cask = "rawtherapee"; full = true; }
  { nix = pkgs.steam; cask = "steam"; full = true; }
  { nix = pkgs.openttd; cask = "openttd"; full = true; }
  { nix = pkgs.moonlight-qt; cask = "moonlight"; full = true; }
  # the homebrew cask is disabled upstream (fails gatekeeper)
  { nix = pkgs.tuxguitar; full = true; }

  # no linux client
  { cask = "whatsapp"; }
  { cask = "microsoft-teams"; }
  { cask = "microsoft-outlook"; }
]
