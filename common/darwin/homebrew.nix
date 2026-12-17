{ config, inputs, ... }: {
  imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];

  # installs brew itself declaratively; homebrew.* below only manages what brew installs
  nix-homebrew = {
    enable = true;
    user = config.custom.username;
  };

  # GUI apps come from casks: nixpkgs .app bundles miss spotlight indexing and macos permission prompts
  homebrew = {
    enable = true;
    onActivation.cleanup = "uninstall";
    casks = [
      "kitty"
      "brave-browser"
      "zen"
      "visual-studio-code"
      "zed"
      "bitwarden"
      "spotify"
    ];
  };
}
