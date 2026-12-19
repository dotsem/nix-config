{
  # the app itself comes from the "omniwm" cask (homebrew.nix): a fixed /Applications path
  # keeps the accessibility grant across updates, a /nix/store path would reset it each time
  launchd.user.agents.omniwm.serviceConfig = {
    ProgramArguments = [ "/Applications/OmniWM.app/Contents/MacOS/OmniWM" ];
    RunAtLoad = true;
    KeepAlive = true;
  };
}
