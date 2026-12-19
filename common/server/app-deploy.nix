{ config, lib, ... }:
{
  options.appDeploy.keys = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    description = "SSH deployment key per application on this host.";
  };

  config = {
    users.users = lib.mapAttrs' (app: key: lib.nameValuePair "deploy-${app}" {
      isNormalUser = true;
      homeMode = "0700";
      linger = true;
      autoSubUidGidRange = true;
      openssh.authorizedKeys.keys = [ "restrict ${key}" ];
    }) config.appDeploy.keys;

    virtualisation.docker.rootless = {
      enable = true;
      daemon.settings."log-driver" = "journald";
    };

    systemd.user.services.docker.unitConfig.ConditionUser =
      lib.mkForce (map (app: "|deploy-${app}") (builtins.attrNames config.appDeploy.keys));
  };
}
