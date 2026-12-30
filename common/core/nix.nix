{ lib, ... }: {
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # the schedule is set per os: nixos takes `dates`, nix-darwin takes `interval`
  nix.gc = {
    automatic = true;
    options = lib.mkDefault "--delete-older-than 7d";
  };
}
