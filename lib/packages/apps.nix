# GUI apps for every workstation, one entry per app across NixOS and darwin.
#   nix:  the package on NixOS, and on darwin when there is no cask
#   cask: the homebrew cask on darwin (casks keep spotlight and macos permission prompts working)
#   full: only with custom.desktop.fullProfile.enable
#   reason: why there is no linux package, required when nix is missing
# OS-specific tools stay in common/packages/desktop.nix and common/darwin/homebrew.nix.
{ pkgs, inputs, fullProfile }:
let
  apps = [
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

    { nix = pkgs.codex; cask = "codex"; full = true; }
    { nix = pkgs.t3code; cask = "t3-code"; full = true; }
    { nix = pkgs.gitcomet; cask = "gitcomet"; full = true; }
    { nix = pkgs.android-studio; cask = "android-studio"; full = true; }
    # ios builds additionally need xcode and cocoapods, which nix doesn't provide
    { nix = pkgs.flutter; full = true; }
    { nix = pkgs.postman; cask = "postman"; full = true; }
    { nix = pkgs.insomnia; cask = "insomnia"; full = true; }
    { nix = pkgs.jetbrains-toolbox; cask = "jetbrains-toolbox"; full = true; }
    { nix = pkgs.staruml; cask = "staruml"; full = true; }

    { nix = pkgs.libreoffice-still; cask = "libreoffice-still"; full = true; }
    { nix = pkgs.obsidian; cask = "obsidian"; full = true; }
    { nix = pkgs.audacity; cask = "audacity"; full = true; }
    { nix = pkgs.blender; cask = "blender"; full = true; }
    { nix = pkgs.gimp; cask = "gimp"; full = true; }
    { nix = pkgs.prismlauncher; cask = "prismlauncher"; full = true; }
    { nix = pkgs.rpi-imager; cask = "raspberry-pi-imager"; full = true; }

    { cask = "whatsapp"; reason = "no linux client"; }
    { cask = "microsoft-teams"; reason = "no linux client"; }
    { cask = "microsoft-outlook"; reason = "no linux client"; }
  ];
  unexplained = builtins.filter (app: !(app ? nix) && !(app ? reason)) apps;
in
if unexplained != [ ] then
  throw "lib/packages/apps.nix: add a nix package or a reason for: ${toString (map (app: app.cask) unexplained)}"
else
  builtins.filter (app: fullProfile || !(app.full or false)) apps
