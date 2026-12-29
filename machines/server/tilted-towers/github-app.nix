{
  config,
  pkgs,
  lib,
  ...
}:
let
  agents = lib.filterAttrs (_: u: u.github != null) config.custom.agents.users;
  keyName = name: "github_app_key_${name}";

  # shortcut: one installation (account) per agent, mint a token per owner once an app must cover an org too
  refreshToken = pkgs.writeShellApplication {
    name = "refresh-github-app-token";
    runtimeInputs = with pkgs; [
      coreutils
      curl
      jq
      openssl
    ];
    text = builtins.readFile ./refresh-github-app-token.sh;
  };
in
{
  # merges into the agent submodule declared in agents.nix
  options.custom.agents.users = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options.github = lib.mkOption {
          description = ''
            GitHub App this agent acts as. Its private key goes in secrets.yaml as
            github_app_key_<agent>. Without this, the agent uses the shared github_token.
          '';
          default = null;
          type = lib.types.nullOr (
            lib.types.submodule {
              options = {
                slug = lib.mkOption {
                  type = lib.types.str;
                  description = "App slug, as in github.com/apps/<slug>.";
                };
                clientId = lib.mkOption {
                  type = lib.types.str;
                  description = "Client ID from the app's settings page.";
                };
                botId = lib.mkOption {
                  type = lib.types.ints.positive;
                  description = "User ID of <slug>[bot], not the App ID: `gh api 'users/<slug>[bot]' --jq .id`.";
                };
                owner = lib.mkOption {
                  type = lib.types.str;
                  default = "dotsem";
                  description = "User account the app is installed on.";
                };
              };
            }
          );
        };
      }
    );
  };

  config = {
    sops.secrets = lib.mapAttrs' (name: _: lib.nameValuePair (keyName name) { }) agents;

    systemd.services = lib.mkMerge (
      lib.mapAttrsToList (name: u: {
        "github-token-${name}" = {
          description = "Refresh the GitHub App token of agent ${name}";
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          environment = {
            APP_CLIENT_ID = u.github.clientId;
            APP_OWNER = u.github.owner;
            TOKEN_USER = name;
          };
          serviceConfig = {
            Type = "oneshot";
            ExecStart = lib.getExe refreshToken;
            Restart = "on-failure";
            RestartSec = "1min";
            # runs as root so the agent can use its token but never read the private key
            LoadCredential = "app-key:${config.sops.secrets.${keyName name}.path}";
            RuntimeDirectory = "agent-github/${name}";
            RuntimeDirectoryPreserve = true;
            CapabilityBoundingSet = [ "CAP_CHOWN" ];
            NoNewPrivileges = true;
            PrivateDevices = true;
            PrivateTmp = true;
            ProtectHome = true;
            ProtectSystem = "strict";
          };
        };

        "t3code-${name}" = {
          after = [ "github-token-${name}.service" ];
          wants = [ "github-token-${name}.service" ];
          # env vars win over any user.name left in the agent's ~/.gitconfig
          environment = rec {
            GIT_AUTHOR_NAME = "${u.github.slug}[bot]";
            GIT_AUTHOR_EMAIL = "${toString u.github.botId}+${u.github.slug}[bot]@users.noreply.github.com";
            GIT_COMMITTER_NAME = GIT_AUTHOR_NAME;
            GIT_COMMITTER_EMAIL = GIT_AUTHOR_EMAIL;
          };
        };
      }) agents
    );

    # tokens live one hour, so every token still has at least half an hour left
    systemd.timers = lib.mapAttrs' (
      name: _:
      lib.nameValuePair "github-token-${name}" {
        description = "Refresh the GitHub App token of agent ${name}";
        wantedBy = [ "timers.target" ];
        timerConfig.OnCalendar = "*:0/30";
      }
    ) agents;
  };
}
