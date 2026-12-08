{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.custom.agents;
  keys = import ../../../lib/keys.nix;

  tools = with pkgs; [
    codex
    t3code
    gh
    ripgrep
    fd
    jq
    nodejs
    pnpm
    bun
    python3
    go
    gopls
    gnumake
    gcc
    podman
  ];

  secretNames = [
    "github_token"
    "homebox_token"
    "grocy_api_key"
  ];
in
{
  options.custom.agents.users = lib.mkOption {
    description = "Agent accounts. Each gets its own home and its own t3code instance.";
    default = { };
    type = lib.types.attrsOf (
      lib.types.submodule {
        options.port = lib.mkOption {
          type = lib.types.port;
          description = "t3code HTTP port, reachable over the tailnet only.";
        };
      }
    );
  };

  config = {
    environment.systemPackages = tools;

    virtualisation.podman = {
      enable = true;
      dockerCompat = true;
    };

    programs.git = {
      enable = true;
      config.credential."https://github.com".helper = "!gh auth git-credential";
    };

    # agents never get sudo or the wheel group
    users.users = lib.mapAttrs (_: _: {
      isNormalUser = true;
      linger = true; # keeps rootless podman containers alive after logout
      openssh.authorizedKeys.keys = [
        keys.toasterBTW
        keys.bitwarden
      ];
    }) cfg.users;

    systemd.tmpfiles.rules = lib.mapAttrsToList (n: _: "d /home/${n}/workspace 0755 ${n} users -") cfg.users;

    # shortcut: all agents share one set of tokens, give each its own sops entries once they need different scopes
    sops.secrets = lib.genAttrs secretNames (_: { });
    sops.templates.agent-env = {
      restartUnits = map (n: "t3code-${n}.service") (lib.attrNames cfg.users);
      content = ''
        GH_TOKEN=${config.sops.placeholder.github_token}
        HOMEBOX_TOKEN=${config.sops.placeholder.homebox_token}
        GROCY_API_KEY=${config.sops.placeholder.grocy_api_key}
      '';
    };

    systemd.services = lib.mapAttrs' (
      name: u:
      lib.nameValuePair "t3code-${name}" {
        description = "T3 Code for agent ${name}";
        wantedBy = [ "multi-user.target" ];
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        # system profile covers tools + packages.nix; /run/wrappers carries newuidmap/newgidmap for rootless podman
        path = [ "/run/current-system/sw" "/run/wrappers" ];
        serviceConfig = {
          User = name;
          WorkingDirectory = "/home/${name}";
          EnvironmentFile = config.sops.templates.agent-env.path;
          # binds all interfaces; the firewall only opens the port on tailscale0
          ExecStart = "${lib.getExe' pkgs.t3code "t3"} serve --mode web --no-browser --host 0.0.0.0 --port ${toString u.port} /home/${name}/workspace";
          Restart = "on-failure";
          RestartSec = "5s";
          PrivateTmp = true;
          # NoNewPrivileges omitted on purpose: setuid newuidmap needs it for rootless podman
        };
      }
    ) cfg.users;

    networking.firewall.interfaces.tailscale0.allowedTCPPorts = lib.mapAttrsToList (_: u: u.port) cfg.users;
  };
}
