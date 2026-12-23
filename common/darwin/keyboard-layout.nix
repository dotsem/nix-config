let
  # must match id/name in BelgianPC.keylayout
  belgianPC = {
    InputSourceKind = "Keyboard Layout";
    "KeyboardLayout ID" = -24601;
    "KeyboardLayout Name" = "Belgian PC";
  };
  # macos insists on one apple layout: custom ones are disabled in password fields
  belgianApple = {
    InputSourceKind = "Keyboard Layout";
    "KeyboardLayout ID" = 6;
    "KeyboardLayout Name" = "Belgian";
  };
in
{
  # Copied, not symlinked: macOS ignores symlinked .keylayout files, and the
  # system-wide folder also makes the layout available on the login screen.
  system.activationScripts.postActivation.text = ''
    mkdir -p "/Library/Keyboard Layouts"
    install -m 644 ${./BelgianPC.keylayout} "/Library/Keyboard Layouts/BelgianPC.keylayout"
  '';

  system.defaults.CustomUserPreferences = {
    # best effort: the input menu keeps its own state and may ignore these until a logout
    "com.apple.HIToolbox" = {
      AppleEnabledInputSources = [ belgianPC belgianApple ];
      AppleSelectedInputSources = [ belgianPC ];
      # don't flip back to Belgian per app/document
      AppleGlobalTextInputProperties.TextInputGlobalPropertyPerContextInput = false;
    };
    # 60/61: previous/next input source.
    # 79-82: ctrl+left/right (and with shift) switch spaces, which would swallow word movement in terminals.
    "com.apple.symbolichotkeys".AppleSymbolicHotKeys = {
      "60".enabled = false;
      "61".enabled = false;
      "79".enabled = false;
      "80".enabled = false;
      "81".enabled = false;
      "82".enabled = false;
    };
  };
}
