{ config, inputs, ... }: {
  imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];

  # installs brew itself declaratively; homebrew.* below only manages what brew installs
  nix-homebrew = {
    enable = true;
    user = config.custom.username;
    # adopt a brew that was installed by hand before nix-darwin
    autoMigrate = true;
  };

  # GUI apps come from casks: nixpkgs .app bundles miss spotlight indexing and macos permission prompts
  homebrew = {
    enable = true;
    onActivation.cleanup = "uninstall";
    # C libraries for builds outside nix: apple clang, cmake and pkg-config search /opt/homebrew,
    # never the nix store
    brews = [ "freetype" ];
    # mac-only system tools; apps shared with linux are in lib/packages/apps.nix
    casks = [
      "karabiner-elements"
      # self-updating, so its settings.luau schema can move ahead of the dotfiles config
      "omniwm"
    ];
  };
}
