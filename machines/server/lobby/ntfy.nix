{
  config,
  pkgs,
  lib,
  hosts,
  inputs,
  ...
}:
{
  sops.secrets = {
    ntfy_sem_hash = { };
    ntfy_publisher_hash = { };
    ntfy_publisher_token = { };
  };

  # ntfy reconciles users, acl and tokens from these on every start
  sops.templates."ntfy-env".restartUnits = [ "ntfy-sh.service" ];
  sops.templates."ntfy-env".content = ''
    NTFY_AUTH_USERS='sem:${config.sops.placeholder.ntfy_sem_hash}:admin,publisher:${config.sops.placeholder.ntfy_publisher_hash}:user'
    NTFY_AUTH_ACCESS='publisher:alerts:wo'
    NTFY_AUTH_TOKENS='publisher:${config.sops.placeholder.ntfy_publisher_token}:alerts publisher'
  '';

  # gatus and grafana publish with this token
  sops.templates."ntfy-publisher-env".content = ''
    NTFY_TOKEN=${config.sops.placeholder.ntfy_publisher_token}
  '';

  services.ntfy-sh = {
    enable = true;
    environmentFile = config.sops.templates."ntfy-env".path;
    package = inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.ntfy-sh;
    settings = {
      base-url = "https://ntfy.dotsem.be";
      listen-http = ":8090";
      behind-proxy = true;
      auth-default-access = "deny-all";
      upstream-base-url = "https://ntfy.sh";
    };
  };
}
