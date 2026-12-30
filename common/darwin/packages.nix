{ pkgs, ... }: {
  environment.systemPackages =
    (import ../../lib/packages/core.nix pkgs)
    ++ (import ../../lib/packages/cli.nix pkgs)
    ++ (with pkgs; [
      sops
      age
      ssh-to-age
      just
    ]);

  fonts.packages = import ../../lib/packages/fonts.nix pkgs;
}
