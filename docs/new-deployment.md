# Add a new deployment

Let the CI of a project deploy a container to one of the servers, without giving it access to that server.

Every project gets its own SSH key and user. That key can do one thing: ask the server to start an image of that project. The server runs its own copy of the deploy script, waits until the container is healthy, and puts the previous version back when it isn't. The module behind this is [`nixos/server/deploys.nix`](../nixos/server/deploys.nix).

```text
GitHub Actions  ── ssh deploy-<project>@<host> sha256:<digest> ──►  server
                                                                     checks the digest
                                                                     starts that image
job turns green or red  ◄── exit code and logs ──                    healthy, or rollback
```

Placeholders used below:

| Placeholder | Meaning |
| :--- | :--- |
| `<project>` | short name, e.g. `dotminos` |
| `<env>` | `staging` or `production` |
| `<host>`, `<ip>` | `salty-springs` for staging, `retail-row` for production, see [`lib/hosts.nix`](../lib/hosts.nix) |
| `<port>` | free port on `<host>` |
| `<domain>` | public address, e.g. `dotminos.dotsem.be` |

Do steps 2 to 6 once per environment. Staging and production each get their own key.

## 1. Prepare the project

The easiest start is copying these from [dotminos](https://github.com/dotsem/dotminos) and replacing the name everywhere:

| File | Must do |
| :--- | :--- |
| `docker-compose.yaml` | use `${IMAGE}` and `${PORT}`, have a `healthcheck`, and a unique `name` and `container_name` |
| `scripts/deploy.sh` | take an image and a state folder, read `PORT`, exit with an error when the container isn't healthy |
| `Dockerfile` | carry the label `org.opencontainers.image.source`, which `deploy.sh` uses to clean up old images |
| `.github/actions/deploy` | connect over Tailscale and send the digest to `deploy-<project>@<host>` |

- **No health check, no rollback:** without one, a container that starts but doesn't work counts as healthy.
- **One image and one port per project.** The module doesn't support more.
- Other people should be able to run the project with only `docker compose up` and an `.env`. Ship an `.env.example`, and never let the project depend on this repo.

Push this to GitHub before step 4, which needs the commit.

## 2. Create the key

```bash
ssh-keygen -t ed25519 -N "" -C <env>-<project> -f ~/.ssh/<project>-<env>
```

Add the content of the `.pub` file to [`lib/keys.nix`](../lib/keys.nix) as `<env>-<project>`. Don't add it to the keys of `sem`: that user is in the `docker` group, which equals root.

## 3. Choose a port

Look at `allowedTCPPorts` and `custom.server.deploys` in `machines/server/<host>/configuration.nix` and pick one that isn't used. The module opens it, for `battle-bus` only.

## 4. Add it to the server

In `machines/server/<host>/configuration.nix`:

```nix
custom.server.deploys.<project> = {
  key = keys.<env>-<project>;
  image = "ghcr.io/dotsem/<project>";
  port = <port>;
  repo = "<project>";
  rev = "<full commit sha>";
  hash = "<hash>";
};
```

Set `owner` too when the repo isn't under `dotsem`.

`rev` is the commit whose `docker-compose.yaml` and `scripts/deploy.sh` run **as root** on the server, so read both files first. Get its hash with:

```bash
nix flake prefetch --json github:dotsem/<project>/<full commit sha> | jq -r .hash
```

### Settings and secrets

Skip this when the app doesn't need any.

| Kind | Where |
| :--- | :--- |
| Read by the app, not secret | `env` |
| Read by the app, secret | sops, through `secretEnvFile` |
| Built into a frontend (`VITE_…`) | the project itself. Visitors can read it, so never a secret |

Add the secret with `sops machines/server/<host>/secrets.yaml`, then:

```nix
sops.secrets.<project>_db_password = { };
sops.templates.<project>-env.content = ''
  DB_PASSWORD='${config.sops.placeholder.<project>_db_password}'
'';

custom.server.deploys.<project> = {
  # …
  env = {
    APP_ENV = "production";
  };
  secretEnvFile = config.sops.templates.<project>-env.path;
};
```

The compose file picks them up as `${APP_ENV}` and `${DB_PASSWORD}`.

- **`env` is public:** it ends up in the nix store and in this repo.
- **Keep the single quotes,** otherwise compose can change a `$` in the value. Write a `'` inside the value as `\'`.

## 5. Make it reachable

1. Add `<domain>` to [`machines/server/battle-bus/nginx.nix`](../machines/server/battle-bus/nginx.nix), pointing to `<port>` on `<host>`. Copy the entry of dotminos: the staging one also hides the site from search engines. Add `proxyWebsockets = true;` when the app uses websockets.
2. In Cloudflare, route `<domain>` to the tunnel.

Then stage the changes, since flakes ignore untracked files, and deploy:

```bash
git add -A
just <host>
just battle-bus
```

Test the key before CI needs it. This only works if everything is right, and starts nothing:

```bash
ssh -o IdentitiesOnly=yes -i ~/.ssh/<project>-<env> deploy-<project>@<ip>
# expected an image digest: sha256:<64 hex characters>
```

## 6. Set up GitHub

Under **Settings** → **Environments**, create `<env>`. **Limit it before adding secrets,** otherwise every branch can use them:

| Environment | Deployment branches and tags |
| :--- | :--- |
| `staging` | branch `main` |
| `production` | tag `v*` |

Then fill it in. Always in the environment, never at repository level:

```bash
gh secret set SSH_PRIVATE_KEY --env <env> --repo dotsem/<project> < ~/.ssh/<project>-<env>
gh secret set TS_OAUTH_CLIENT_ID --env <env> --repo dotsem/<project>
gh secret set TS_OAUTH_SECRET --env <env> --repo dotsem/<project>
gh variable set SSH_HOST --env <env> --repo dotsem/<project> --body <ip>
gh variable set SSH_KNOWN_HOSTS --env <env> --repo dotsem/<project> --body "$(grep '^<ip> ssh-ed25519' ~/.ssh/known_hosts)"
```

Finally, under **Settings** → **Rules**, add a tag ruleset for `v*` that restricts creating, updating and deleting to you. Otherwise everyone with write access can release to production.

## 7. First deploy

1. Merge to `main`. The first run usually fails, because a new GHCR package is private and the server can't download it.
2. Open the package on GitHub → **Package settings** → **Change visibility** → **Public**.
3. Re-run the failed job and check the staging site.
4. Release it:

   ```bash
   git tag v0.1.0
   git push origin v0.1.0
   ```

Once the site is live, add it to Gatus and Homepage in [`machines/server/lobby`](../machines/server/lobby) and run `just lobby`. Doing that earlier sends alerts about a site that doesn't exist yet.

## Changing it later

| Change | What to do |
| :--- | :--- |
| A new version of the app | nothing here, CI does it |
| `docker-compose.yaml` or `scripts/deploy.sh` | read the diff, update `rev` and `hash`, `just <host>`, then deploy again |
| `env` or a secret | `just <host>`, then deploy again. A rebuild alone doesn't restart the container |
| Replace the key | new key in `lib/keys.nix`, `just <host>`, then update `SSH_PRIVATE_KEY` |
| Remove the project | `docker rm -f <container>` on the server, then delete its entry, key, virtual host and volumes |

To deploy again without a new version, re-run the last deploy job in GitHub Actions.

## Troubleshooting

| Symptom | Cause and fix |
| :--- | :--- |
| `hash mismatch in fixed-output derivation` | `rev` changed but `hash` didn't. Copy the hash from the line that starts with `got:`. |
| `Permission denied (publickey)` | The server isn't rebuilt yet, or the private key in GitHub belongs to the other environment. |
| `Host key verification failed` | `SSH_KNOWN_HOSTS` is empty, has the wrong `<ip>`, or the server was reinstalled. |
| `expected an image digest` in CI | The step that looks up the digest returned nothing. Check the log of the push. |
| `denied` or `unauthorized` while pulling | The GHCR package is still private. |
| `did not become healthy` | The logs of the container are in the job output. The previous version is running again. |
| A variable is empty in the container | It is missing in `env` or the sops template, or the deploy wasn't run again after the rebuild. |
| 502 on `<domain>` | Nothing runs on `<port>` yet, or the port in `nginx.nix` is wrong. |
