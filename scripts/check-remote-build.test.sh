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

fail() { printf 'FAIL %s\n%s\n' "$1" "$out"; exit 1; }
fake_ssh() { printf '#!/bin/sh\n%s\n' "$1" >"$tmp/bin/ssh"; chmod +x "$tmp/bin/ssh"; }
check() { rc=0; out=$(bash "$script" testhost 192.0.2.1 2>&1) || rc=$?; }

fake_ssh 'cat' # the server has nothing
check
[ "$rc" -eq 1 ] || fail "missing packages must block the deploy, got exit $rc"
listed=$(sed -n 's/^  \(.*[^ ]\) *$/\1/p' <<<"$out" | sort)
expected=$(printf '%s\n' 'compiled-1.0' 'huge-1.0 (HEAVY)' 'multi-source-1.0' 'structured-1.0')
[ "$listed" = "$expected" ] || fail "must list exactly the packages that compile"
echo "ok   blocks and lists exactly the packages that compile"

fake_ssh 'cat >/dev/null' # the server has everything
check
[ "$rc" -eq 0 ] || fail "nothing is missing, so the deploy must pass, got exit $rc"
echo "ok   passes when the server has every package"
