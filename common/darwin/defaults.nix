{
  system.defaults = {
    dock = {
      autohide = true;
      mru-spaces = false;
    };
    finder = {
      AppleShowAllExtensions = true;
      FXPreferredViewStyle = "clmv";
    };
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      KeyRepeat = 2;
      InitialKeyRepeat = 15;
      # held keys repeat instead of opening the accent popup
      ApplePressAndHoldEnabled = false;
      # tab through all controls; 3 is the pre-sonoma value
      AppleKeyboardUIMode = 2;
    };
    # karabiner swaps ctrl and fn, so a stray fn tap would open the emoji picker; needs a restart
    hitoolbox.AppleFnUsageType = "Do Nothing";
    trackpad = {
      Clicking = true;
      TrackpadRightClick = true;
      # three- and four-finger swipes belong to omniwm (columns, workspaces, overview, like niri);
      # three-finger drag would fight over the same fingers
      TrackpadThreeFingerDrag = false;
      TrackpadThreeFingerHorizSwipeGesture = 0;
      TrackpadThreeFingerVertSwipeGesture = 0;
      TrackpadFourFingerHorizSwipeGesture = 0;
      TrackpadFourFingerVertSwipeGesture = 0;
    };
  };
}
