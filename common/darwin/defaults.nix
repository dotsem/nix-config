{ config, ... }: {
  power.sleep.display = 5;

  system.defaults = {
    dock = {
      autohide = true;
      mru-spaces = false;
    };
    finder = {
      AppleShowAllExtensions = true;
      AppleShowAllFiles = true;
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
      "com.apple.trackpad.forceClick" = false;
    };
    hitoolbox.AppleFnUsageType = "Do Nothing";
    trackpad = {
      Clicking = true;
      TrackpadRightClick = true;
      # pc habit: pressing the bottom-right corner is a right click (see activation below)
      TrackpadCornerSecondaryClick = 2;
      # one click depth instead of click + a firmer "force click" for look up/preview
      ForceSuppressed = true;
      FirstClickThreshold = 2;
      SecondClickThreshold = 2;
      # three- and four-finger swipes belong to omniwm (columns, workspaces, overview, like niri);
      # three-finger drag would fight over the same fingers
      TrackpadThreeFingerDrag = false;
      TrackpadThreeFingerHorizSwipeGesture = 0;
      TrackpadThreeFingerVertSwipeGesture = 0;
      TrackpadFourFingerHorizSwipeGesture = 0;
      TrackpadFourFingerVertSwipeGesture = 0;
    };
  };

  # The corner click also needs this per-host key, which system.defaults can't write, and
  # trackpad prefs are only read at login unless activateSettings pokes the driver.
  system.activationScripts.postActivation.text = ''
    sudo -u ${config.custom.username} defaults -currentHost write -g com.apple.trackpad.trackpadCornerClickBehavior -int 1
    sudo -u ${config.custom.username} /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
  '';
}
