{ config, pkgs, inputs, ... }:
let
  apps = import ../../lib/packages/apps.nix {
    inherit pkgs inputs;
    fullProfile = config.custom.desktop.fullProfile.enable;
  };
in
{
  homebrew.casks = map (app: app.cask) (builtins.filter (app: app ? cask) apps);
  environment.systemPackages = map (app: app.nix) (builtins.filter (app: !(app ? cask)) apps);
}
