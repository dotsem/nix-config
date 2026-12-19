{ pkgs, ... }: {
  # puts OmniWM.app in /Applications/Nix Apps and omniwmctl on PATH
  environment.systemPackages = [ pkgs.omniwm ];

  launchd.user.agents.omniwm.serviceConfig = {
    ProgramArguments = [ "${pkgs.omniwm}/bin/OmniWM" ];
    RunAtLoad = true;
    KeepAlive = true;
  };
}
