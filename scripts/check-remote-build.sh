#!/usr/bin/env bash
# Fails when building <host> on <ip> would compile packages there that its free memory may not fit.
set -euo pipefail
host=$1 ip=$2

plan=$(nix build --dry-run ".#nixosConfigurations.${host}.config.system.build.toplevel" 2>&1) || { echo "$plan" >&2; exit 1; }
drvs=$(awk '/will be built:$/{b=1;next} /will be fetched/{b=0} b&&/\.drv$/{print $1}' <<<"$plan")
[ -n "$drvs" ] || exit 0

# Every deploy "builds" hundreds of config files; only real packages have both a version and a src(s).
# dontBuild marks repackaged prebuilt binaries, big-parallel is how nixpkgs tags its heaviest builds.
pkgs=$(xargs nix derivation show <<<"$drvs" | jq -r '
  (.derivations // .)[]
  | (.structuredAttrs // .env // error("unknown derivation format")) as $e
  | select($e.version and ($e.src // $e.srcs) and .outputs.out.path and ($e.dontBuild // "") == "")
  | "/nix/store/" + (.outputs.out.path | ltrimstr("/nix/store/"))
    + (if $e.requiredSystemFeatures // "" | tostring | contains("big-parallel") then " (HEAVY)" else "" end)')
[ -n "$pkgs" ] || exit 0

# the dry run only knows this machine's store, so drop what the server already has
# shellcheck disable=SC2016 # expands on the server
reply=$(ssh "root@${ip}" '
  grep "^MemAvailable:" /proc/meminfo || { echo "cannot read free memory" >&2; exit 1; }
  while read -r p tag; do [ -e "$p" ] || echo "$p $tag"; done' <<<"$pkgs")
read -r _ free_kb _ <<<"$reply"
missing=$(tail -n +2 <<<"$reply")
[ -n "$missing" ] || exit 0

echo "${host} has $((free_kb / 1024)) MB memory free and would compile these itself:" >&2
sed -E 's|/nix/store/[^-]+-|  |' <<<"$missing" >&2

# an estimate: ordinary packages fit in this, heavy ones can outgrow any small server
min_free_kb=$((4 * 1024 * 1024))
[[ $free_kb -ge $min_free_kb && $missing != *"(HEAVY)"* ]] && exit 0

echo "stopped: that needs $((min_free_kb / 1024)) MB free and no HEAVY package (add --force to deploy anyway)" >&2
exit 1
