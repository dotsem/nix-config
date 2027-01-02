# Lets CI of a project start one image of that project here, and nothing else:
#   ssh deploy-<name>@<host> sha256:<digest>
{
  config,
  lib,
  pkgs,
  hosts,
  ...
}:
let
  cfg = config.custom.server.deploys;

  userOf = name: "deploy-${name}";
  stateOf = name: "/var/lib/${userOf name}";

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
    ++ lib.optional (d.secretEnvFile != null) d.secretEnvFile;

  # root: the only part that touches docker
  deployOf =
    name: d:
    let
      source = pkgs.fetchFromGitHub { inherit (d) owner repo rev hash; };
      envFiles = envFilesOf name d;
    in
    pkgs.writeShellApplication {
      name = userOf name;
      runtimeInputs = [
        config.virtualisation.docker.package
        pkgs.util-linux
      ];
      text = ''
        if [[ ! "''${1:-}" =~ ^sha256:[0-9a-f]{64}$ ]]; then
          echo "expected an image digest: sha256:<64 hex characters>" >&2
          exit 2
        fi
        export PORT=${toString d.port}
        ${lib.optionalString (envFiles != [ ]) "export COMPOSE_ENV_FILES=${lib.escapeShellArg (lib.concatStringsSep "," envFiles)}"}
        exec bash ${source}/scripts/deploy.sh "${d.image}@$1" ${stateOf name}
      '';
    };

  # sshd runs this whatever the client asks for, the request itself is only ever an argument
  requestOf =
    name: d:
    pkgs.writeShellScript "${userOf name}-request" ''
      exec ${config.security.wrapperDir}/sudo -n ${lib.getExe (deployOf name d)} "$SSH_ORIGINAL_COMMAND"
    '';
in
{
  options.custom.server.deploys = lib.mkOption {
    default = { };
    description = ''
      Projects that CI may deploy here. The project brings docker-compose.yaml and
      scripts/deploy.sh, which takes an image and a state folder and reads PORT.
    '';
    type = lib.types.attrsOf (
      lib.types.submodule {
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
              Commit whose compose file and deploy script run as root here. Read the diff before
              moving it. Not a flake input, because the weekly lock update would hide that diff.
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
          secretEnvFile = lib.mkOption {
            # not a path type: nix would copy a path literal into the world-readable store
            type = lib.types.nullOr lib.types.str;
            default = null;
            example = lib.literalExpression "config.sops.templates.myproject-env.path";
            description = ''
              File on this host with secrets, one NAME='value' per line, used the same way as env.
              Single quotes keep a $ in the value literal. Root reads it, so a sops template with its
              default permissions works. A change takes effect on the next deploy.
            '';
          };
        };
      }
    );
  };

  config = lib.mkIf (cfg != { }) {
    assertions = lib.mapAttrsToList (name: d: {
      assertion = !(d.env ? PORT || d.env ? IMAGE);
      message = "custom.server.deploys.${name}.env: PORT and IMAGE are set by the deploy itself.";
    }) cfg;

    users.groups = lib.mapAttrs' (name: _: lib.nameValuePair (userOf name) { }) cfg;

    # not in the docker group: that would be root
    users.users = lib.mapAttrs' (
      name: d:
      lib.nameValuePair (userOf name) {
        isSystemUser = true;
        group = userOf name;
        shell = pkgs.bash;
        openssh.authorizedKeys.keys = [ ''restrict,command="${requestOf name d}" ${d.key}'' ];
      }
    ) cfg;

    security.sudo.extraRules = lib.mapAttrsToList (name: d: {
      users = [ (userOf name) ];
      commands = [
        {
          command = lib.getExe (deployOf name d);
          options = [ "NOPASSWD" ];
        }
      ];
    }) cfg;

    systemd.tmpfiles.rules = lib.mapAttrsToList (name: _: "d ${stateOf name} 0700 root root -") cfg;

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
