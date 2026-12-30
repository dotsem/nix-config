#!/usr/bin/env bash
# Runs check-remote-build.sh with the real nix, whose output it parses, on a made-up host and a fake ssh.
set -euo pipefail
script=$(cd "$(dirname "$0")" && pwd)/check-remote-build.sh

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin" "$tmp/flake"
export PATH="$tmp/bin:$PATH"

# raw derivations keep the test independent of nixpkgs and of any real host; nothing is ever built
cat >"$tmp/flake/flake.nix" <<'NIX'
{
  outputs = _: let
    drv = name: attrs: derivation ({ inherit name; system = "x86_64-linux"; builder = "/bin/sh"; } // attrs);
    pkg = name: attrs: drv "${name}-1.0" ({ version = "1.0"; src = "source"; } // attrs);
  in {
    nixosConfigurations.testhost.config.system.build.toplevel = drv "toplevel" {
      deps = [
        (drv "config-file" { text = "setting"; })
        (drv "helper-script" { src = "source"; })
        (pkg "compiled" { })
        (pkg "structured" { __structuredAttrs = true; dontBuild = false; })
        (drv "multi-source-1.0" { version = "1.0"; srcs = [ "a" "b" ]; })
        (pkg "prebuilt" { dontBuild = true; })
        (pkg "huge" { requiredSystemFeatures = [ "big-parallel" ]; })
      ];
    };
  };
}
NIX
cd -P "$tmp/flake"

limit_kb=$((4 * 1024 * 1024))

fail() { printf 'FAIL %s\n%s\n' "$1" "$out"; exit 1; }
# fake_ssh <free kB> <command that turns the package list on stdin into the missing ones>
fake_ssh() {
  printf '#!/bin/sh\necho "MemAvailable: %s kB"\n%s\n' "$1" "$2" >"$tmp/bin/ssh"
  chmod +x "$tmp/bin/ssh"
}
check() { rc=0; out=$(bash "$script" testhost 192.0.2.1 2>&1) || rc=$?; }
expect_listed() {
  local listed
  listed=$(sed -n 's/^  \(.*[^ ]\) *$/\1/p' <<<"$out" | sort)
  [ "$listed" = "$(printf '%s\n' "$@")" ] || fail "must list exactly the packages that compile"
}

fake_ssh $((limit_kb - 1)) 'grep -v HEAVY'
check
[ "$rc" -eq 1 ] || fail "too little memory must block the deploy, got exit $rc"
expect_listed 'compiled-1.0' 'multi-source-1.0' 'structured-1.0'
echo "ok   blocks just below the memory limit"

fake_ssh "$limit_kb" 'grep -v HEAVY'
check
[ "$rc" -eq 0 ] || fail "enough memory must let normal packages through, got exit $rc"
expect_listed 'compiled-1.0' 'multi-source-1.0' 'structured-1.0'
echo "ok   lists the packages but passes at the memory limit"

fake_ssh $((limit_kb * 100)) 'cat'
check
[ "$rc" -eq 1 ] || fail "a heavy package must block whatever the memory, got exit $rc"
expect_listed 'compiled-1.0' 'huge-1.0 (HEAVY)' 'multi-source-1.0' 'structured-1.0'
echo "ok   blocks a heavy package whatever the memory"

fake_ssh 1 'cat >/dev/null'
check
[ "$rc" -eq 0 ] || fail "nothing is missing, so the deploy must pass, got exit $rc"
[ -z "$out" ] || fail "nothing is missing, so nothing must be listed"
echo "ok   passes when the server has every package"
