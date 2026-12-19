{
  # Copied, not symlinked: macOS ignores symlinked .keylayout files, and the
  # system-wide folder also makes the layout available on the login screen.
  # Selecting it as input source is a one-time step in System Settings.
  system.activationScripts.postActivation.text = ''
    mkdir -p "/Library/Keyboard Layouts"
    install -m 644 ${./BelgianPC.keylayout} "/Library/Keyboard Layouts/BelgianPC.keylayout"
  '';
}
