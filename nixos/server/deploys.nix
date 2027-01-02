# Lets CI of a project start one image of that project here, and nothing else:
#   ssh deploy-<name>@<host> sha256:<digest>
#
# Every project runs in the rootless docker of its own user, so neither its key, its
# containers nor its deploy script can reach root or another project.
{
  config,
  lib,
  pkgs,
  hosts,
  ...
}:
let
  cfg = config.custom.server.deploys;
  docker = config.virtualisation.docker.rootless.package;

  userOf = name: "deploy-${name}";

  # single quotes: compose takes the value literally, so a $ in it stays a $
  envFileOf =
    name: d:
    pkgs.writeText "${userOf name}.env" (
      lib.concatStrings (
        lib.mapAttrsToList (key: value: "${key}='${lib.escape [ "'" ] (toString value)}'\n") d.env
      )
    );
  envFilesOf =
    name: d:
    lib.optional (d.env != { }) "${envFileOf name d}"
    ++ lib.optional (d.secretEnv != { }) config.sops.templates."${userOf name}.env".path;

  # sshd runs this whatever the client asks for. The request is only ever compared and passed on.
  deployOf =
    name: d:
    let
      envFiles = envFilesOf name d;
    in
    pkgs.writeShellApplication {
      name = userOf name;
      runtimeInputs = [
        docker
        pkgs.coreutils
        pkgs.util-linux
      ];
      text = ''
        digest=''${SSH_ORIGINAL_COMMAND:-}
        if [[ ! "$digest" =~ ^sha256:[0-9a-f]{64}$ ]]; then
          echo "expected an image digest: sha256:<64 hex characters>" >&2
          exit 2
        fi
        DOCKER_HOST=unix:///run/user/$(id -u)/docker.sock
        export DOCKER_HOST
        export PORT=${toString d.port}
        ${lib.optionalString (
          envFiles != [ ]
        ) "export COMPOSE_ENV_FILES=${lib.escapeShellArg (lib.concatStringsSep "," envFiles)}"}
        exec bash ${d.source}/scripts/deploy.sh "${d.image}@$digest" ${
          config.users.users.${userOf name}.home
        }/state
      '';
    };
in
{
  options.custom.server.deploys = lib.mkOption {
    default = { };
    description = ''
      Projects that CI may deploy here. The project brings docker-compose.yaml and
      scripts/deploy.sh, which takes an image and a state folder and reads PORT.
    '';
    type = lib.types.attrsOf (
      lib.types.submodule (
        { config, ... }:
        {
          options = {
            key = lib.mkOption {
              type = lib.types.str;
              description = "Public SSH key of the project's CI.";
            };
            image = lib.mkOption {
              type = lib.types.str;
              example = "ghcr.io/owner/project";
              description = "Image without tag. CI only chooses the digest.";
            };
            port = lib.mkOption {
              type = lib.types.port;
              description = "Port on this host, reachable through the ingress only.";
            };
            owner = lib.mkOption {
              type = lib.types.str;
              default = "dotsem";
              description = "GitHub owner of the project.";
            };
            repo = lib.mkOption {
              type = lib.types.str;
              description = "GitHub repo of the project.";
            };
            rev = lib.mkOption {
              type = lib.types.str;
              description = ''
                Commit whose compose file and deploy script run here. Read the diff before moving
                it. Not a flake input, because the weekly lock update would hide that diff.
              '';
            };
            hash = lib.mkOption {
              type = lib.types.str;
              description = "Hash of the repo at rev.";
            };
            env = lib.mkOption {
              type = lib.types.attrsOf (lib.types.either lib.types.str lib.types.int);
              default = { };
              example = {
                APP_ENV = "production";
              };
              description = ''
                Settings that fill in ''${NAME} in the project's compose file. World-readable in the
                nix store, so never a secret. A change takes effect on the next deploy.
              '';
            };
            secretEnv = lib.mkOption {
              type = lib.types.attrsOf lib.types.str;
              default = { };
              example = {
                DB_PASSWORD = "myproject_db_password";
              };
              description = ''
                Like env, but for secrets: maps NAME to a key in this host's secrets.yaml. Only the
                project's user can read them. A ' inside a secret has to be written as \'.
              '';
            };
            source = lib.mkOption {
              type = lib.types.path;
              internal = true;
              default = pkgs.fetchFromGitHub {
                inherit (config)
                  owner
                  repo
                  rev
                  hash
                  ;
              };
              defaultText = "the repo at rev";
            };
          };
        }
      )
    );
  };

  config = lib.mkIf (cfg != { }) {
    assertions = lib.mapAttrsToList (name: d: {
      assertion =
        !(lib.any (key: d.env ? ${key} || d.secretEnv ? ${key}) [
          "PORT"
          "IMAGE"
        ]);
      message = "custom.server.deploys.${name}: PORT and IMAGE are set by the deploy itself.";
    }) cfg;

    users.users = lib.mapAttrs' (
      name: d:
      lib.nameValuePair (userOf name) {
        # a normal user, because rootless docker needs a home and a range of sub-uids
        isNormalUser = true;
        extraGroups = [ "deploys" ];
        homeMode = "0700";
        # starts its docker at boot, nobody ever logs in as this user
        linger = true;
        shell = pkgs.bash;
        openssh.authorizedKeys.keys = [ ''restrict,command="${lib.getExe (deployOf name d)}" ${d.key}'' ];
      }
    ) cfg;

    virtualisation.docker.rootless = {
      enable = true;
      package = config.virtualisation.docker.package;
      # alloy reads the journal, it can't reach the sockets of these users
      daemon.settings."log-driver" = "journald";
    };
    # The unit is installed for every user. Matching on a group keeps it identical when a project
    # is added, otherwise that rebuild would restart the docker of all the others.
    users.groups.deploys = { };
    systemd.user.services.docker.unitConfig.ConditionGroup = "deploys";

    sops = lib.mkIf (lib.any (d: d.secretEnv != { }) (lib.attrValues cfg)) {
      secrets = lib.mkMerge (
        lib.mapAttrsToList (_: d: lib.genAttrs (lib.attrValues d.secretEnv) (_: { })) cfg
      );
      templates = lib.mapAttrs' (
        name: d:
        lib.nameValuePair "${userOf name}.env" {
          owner = userOf name;
          content = lib.concatStrings (
            lib.mapAttrsToList (key: secret: "${key}='${config.sops.placeholder.${secret}}'\n") d.secretEnv
          );
        }
      ) (lib.filterAttrs (_: d: d.secretEnv != { }) cfg);
    };

    networking.firewall.allowedTCPPorts = lib.mapAttrsToList (_: d: d.port) cfg;
    custom.server.portAllowlist = lib.mapAttrs' (
      _: d:
      lib.nameValuePair (toString d.port) [
        hosts.battle-bus.ip
        hosts.battle-bus-sd.ip
      ]
    ) cfg;
  };
}
