{ config, pkgs, ... }: {
  imports = [
    ../common/core/vars.nix
    ./packages.nix
    ./homebrew.nix
    ./apps.nix
    ./defaults.nix
    ./omniwm.nix
    ./middleclick.nix
    ./linearmouse.nix
    ./keyboard-layout.nix
    ./dotfiles-setup.nix
  ];

  nixpkgs.config.allowUnfree = true;

  # assumes the official nix installer; determinate nix owns nix.conf and would need nix.enable = false
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" "@admin" ];
  };
  nix.gc = {
    automatic = true;
    interval = { Weekday = 0; Hour = 3; Minute = 0; };
    options = "--delete-older-than 7d";
  };
  # auto-optimise-store corrupts the store on macos, the scheduled optimiser is the safe variant
  nix.optimise.automatic = true;

  system.primaryUser = config.custom.username;
  # the admin account can't be in users.knownUsers, so nix-darwin won't set its shell: run chsh once
  users.users.${config.custom.username}.home = "/Users/${config.custom.username}";

  environment.variables.SOPS_AGE_KEY_CMD = "security find-generic-password -s sops-age -w";

  programs.fish.enable = true;
  # translate the nix environment to fish at build time; the default (foreign-env) spawns bash
  # on every shell start (~240ms)
  programs.fish.useBabelfish = true;
  # registers fish in /etc/shells, without it chsh refuses it as non-standard
  environment.shells = [ pkgs.fish ];
  programs.direnv.enable = true;

  security.pam.services.sudo_local.touchIdAuth = true;

  system.stateVersion = 6;
}
