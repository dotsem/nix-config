{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.custom.agents;
  keys = import ../../../lib/keys.nix;

  # Values are attribute names, not packages: allowUnfreePredicate reads this map,
  # and forcing pkgs there would recurse through nixpkgs.config.
  providers = {
    codex = { attr = "codex"; unfree = false; };
    claude = { attr = "claude-code"; unfree = true; };
  };
  providerPkgs = names: map (n: pkgs.${providers.${n}.attr}) names;

  tools = with pkgs; [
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
        # the t3code wrapper always prefixes codex onto PATH, so leaving it out does not hide it
        options.providers = lib.mkOption {
          type = lib.types.listOf (lib.types.enum (lib.attrNames providers));
          description = "AI CLIs this agent gets. Each needs a one-time login as the agent user.";
        };
      }
    );
  };

  config = {
    environment.systemPackages = tools;

    nixpkgs.config.allowUnfreePredicate =
      pkg: lib.elem (lib.getName pkg) (lib.mapAttrsToList (_: p: p.attr) (lib.filterAttrs (_: p: p.unfree) providers));

    virtualisation.podman = {
      enable = true;
      dockerCompat = true;
    };

    programs.git = {
      enable = true;
      config.credential."https://github.com".helper = "!gh auth git-credential";
    };

    # agents never get sudo or the wheel group
    # providers stay out of /run/current-system/sw, otherwise every agent's t3code would see them
    users.users = lib.mapAttrs (_: u: {
      isNormalUser = true;
      packages = providerPkgs u.providers;
      linger = true; # keeps rootless podman containers alive after logout
      openssh.authorizedKeys.keys = [
        keys.toasterBTW
        keys.bitwarden
      ];
    }) cfg.users // {
      sem.packages = providerPkgs (lib.attrNames providers);
    };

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
        path = [ "/run/current-system/sw" "/run/wrappers" ] ++ providerPkgs u.providers;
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
