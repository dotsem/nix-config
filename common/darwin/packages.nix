{ pkgs, ... }: {
  environment.systemPackages =
    (import ../../lib/packages/core.nix pkgs)
    ++ (import ../../lib/packages/cli.nix pkgs)
    ++ (with pkgs; [
      sops
      age
      ssh-to-age
      just
      # ios builds additionally need xcode and cocoapods, which nix doesn't provide
      flutter
      android-tools
    ]);

  fonts.packages = import ../../lib/packages/fonts.nix pkgs;
}
