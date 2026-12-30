{ pkgs, ... }: {
  environment.systemPackages =
    (import ../common/core/packages.nix pkgs)
    ++ (import ../common/desktop/cli.nix pkgs)
    ++ (with pkgs; [
      sops
      age
      ssh-to-age
      just
    ]);

  fonts.packages = import ../common/desktop/fonts.nix pkgs;
}
