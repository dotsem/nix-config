{
  # three-finger tap = middle click (open link in new tab); macos has no native mapping for it.
  # App comes from the "middleclick" cask (homebrew.nix), fixed path keeps the accessibility grant.
  launchd.user.agents.middleclick.serviceConfig = {
    ProgramArguments = [ "/Applications/MiddleClick.app/Contents/MacOS/MiddleClick" ];
    RunAtLoad = true;
    KeepAlive = true;
  };

  # the native three-finger tap opens look up, which would fire on the same tap
  system.defaults.trackpad.TrackpadThreeFingerTapGesture = 0;
}
