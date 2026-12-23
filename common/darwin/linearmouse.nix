{
  # macos has no setting to turn off wheel acceleration. The scroll step itself is set in the
  # dotfiles (macos/linearmouse).
  # App comes from the "linearmouse" cask (homebrew.nix), fixed path keeps the accessibility grant.
  launchd.user.agents.linearmouse.serviceConfig = {
    ProgramArguments = [ "/Applications/LinearMouse.app/Contents/MacOS/LinearMouse" ];
    RunAtLoad = true;
    KeepAlive = true;
  };
}
