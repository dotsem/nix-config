# Trades the app's private key for a one-hour installation token and stores it for the agent.
# systemd sets CREDENTIALS_DIRECTORY and RUNTIME_DIRECTORY; github-app.nix sets the rest.
api="https://api.github.com"

b64url() { basenc --base64url -w0 | tr -d '='; }

# the bearer goes through stdin to keep it out of /proc/<pid>/cmdline
github() {
  local bearer="$1"
  shift
  printf 'Authorization: Bearer %s\n' "$bearer" |
    curl --fail --silent --show-error --max-time 20 \
      -H @- -H "Accept: application/vnd.github+json" "$@"
}

now=$(date +%s)
header=$(printf '{"alg":"RS256","typ":"JWT"}' | b64url)
# backdated a minute for clock drift; GitHub rejects anything valid for over 10 minutes
payload=$(jq -cjn --arg iss "$APP_CLIENT_ID" --argjson now "$now" \
  '{iat: ($now - 60), exp: ($now + 540), iss: $iss}' | b64url)
signature=$(printf '%s.%s' "$header" "$payload" |
  openssl dgst -sha256 -sign "$CREDENTIALS_DIRECTORY/app-key" -binary | b64url)
jwt="$header.$payload.$signature"

installation=$(github "$jwt" "$api/users/$APP_OWNER/installation" | jq -er .id)

# written next to the target and renamed, so readers never see a partial token
tmp=$(mktemp "$RUNTIME_DIRECTORY/token.XXXXXX")
trap 'rm -f "$tmp"' EXIT
github "$jwt" -X POST "$api/app/installations/$installation/access_tokens" | jq -er .token >"$tmp"
chown "$TOKEN_USER" "$tmp"
mv -f "$tmp" "$RUNTIME_DIRECTORY/token"
