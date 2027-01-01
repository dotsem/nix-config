#!/usr/bin/env bash
# Runs rebuild-all.sh with the real parallel and tmux, on made-up hosts and a fake just.
# shellcheck disable=SC2016 # wait_for evaluates its command later
set -euo pipefail
script=$(cd "$(dirname "$0")" && pwd)/rebuild-all.sh

tmp=$(mktemp -d)
# a private socket directory keeps the test away from the user's own tmux server
export TMUX_TMPDIR=$tmp TMPDIR=$tmp
unset TMUX
trap 'tmux kill-server 2>/dev/null || true; rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
export PATH="$tmp/bin:$PATH"

cat >"$tmp/bin/just" <<'SH'
#!/bin/sh
echo "args: $*"
echo "problem on stderr" >&2
case $1 in bad*) exit 3 ;; slow*) sleep 30 ;; esac
SH
chmod +x "$tmp/bin/just"

fail() { printf 'FAIL %s\n%s\n' "$1" "$out"; exit 1; }
run() { rc=0; out=$(bash "$script" "$@" 2>&1) || rc=$?; }
expect_line() { grep -qxF -- "$1" <<<"$out" || fail "missing line: $1"; }
# wait_for <description> <command>
wait_for() {
  local _
  for _ in $(seq 100); do
    if eval "$2"; then return; fi
    sleep 0.1
  done
  out=$(tmux list-windows -a 2>&1 || true)
  fail "timed out waiting for $1"
}

run good-a good-b
[ "$rc" -eq 0 ] || fail "all hosts succeeded, got exit $rc"
expect_line $'good-a\targs: good-a'
expect_line $'good-b\tproblem on stderr'
expect_line "ok   good-a"
echo "ok   tags every line with its host"

run bad-a good-a bad-b
[ "$rc" -eq 1 ] || fail "a failed host must fail the run, got exit $rc"
expect_line "FAIL bad-a"
expect_line "ok   good-a"
expect_line "FAIL bad-b"
echo "ok   keeps going after a failure and reports each host"

run --force good-a
expect_line $'good-a\targs: good-a --force'
echo "ok   passes --force to every host"

run --recipe "some-recipe --option value" --force good-a
expect_line $'good-a\targs: some-recipe --option value good-a --force'
echo "ok   runs the given recipe with the host as argument"

run --jobs 1 good-a good-b
[ "$rc" -eq 0 ] || fail "--jobs must be accepted, got exit $rc"
[ "$(grep -c 'args: ' <<<"$out")" -eq 2 ] || fail "--jobs 1 must still deploy every host"
echo "ok   accepts a job limit"

run --jobs 1
[ "$rc" -eq 2 ] || fail "no hosts must be a usage error, got exit $rc"
echo "ok   refuses to run without hosts"

tmux new-session -d -s test -n main "bash '$script' --tmux good-a bad-a; echo \$? >'$tmp/rc'; sleep 60"
wait_for "a window per host with its result" \
  '[ "$(tmux list-windows -t test -F "#W" | sort | xargs)" = "FAIL bad-a main ok good-a" ]'
wait_for "the host's own log in its window" \
  'tmux capture-pane -p -t "test:=FAIL bad-a" | grep -q "args: bad-a"'
wait_for "the summary" 'tmux capture-pane -p -t test:main | grep -q "enter to close"'
tmux send-keys -t test:main Enter
wait_for "the exit code" '[ -s "$tmp/rc" ]'
out=$(cat "$tmp/rc")
[ "$out" = 1 ] || fail "tmux mode must keep the exit code"
[ "$(tmux list-windows -t test -F '#W')" = main ] || fail "host windows must close with the run"
echo "ok   shows each host in its own tmux window"

rm "$tmp/rc"
# eleven hosts only fit in a small terminal when the panes are evenly tiled
tmux new-session -d -s panes -n main -x 80 -y 24 \
  "bash '$script' --panes good-{a..j} bad-a; echo \$? >'$tmp/rc'; sleep 60"
wait_for "a titled pane per host with its result" \
  '[ "$(tmux list-panes -t panes:main -F "#{@host}" | grep -c "^ok good-\|^FAIL bad-a$")" -eq 11 ]'
out=$(tmux list-panes -t panes:main -F '#{@host}' | sed 1d | sed 's/^[^ ]* //' | xargs)
[ "$out" = "$(echo good-{a..j} bad-a)" ] || fail "panes must follow the host order"
[ "$(tmux list-windows -t panes -F '#W')" = main ] || fail "all panes must share one window"
wait_for "the summary" 'tmux capture-pane -p -t panes:main.0 | grep -q "enter to close"'
pane=$(tmux list-panes -t panes:main -F '#{pane_id} #{@host}' | sed -n 's/ FAIL bad-a$//p')
tmux capture-pane -p -t "$pane" | grep -q "args: bad-a" || fail "a pane must show its host's own log"
tmux send-keys -t panes:main.0 Enter
wait_for "the exit code" '[ -s "$tmp/rc" ]'
out=$(cat "$tmp/rc")
[ "$out" = 1 ] || fail "panes mode must keep the exit code"
[ "$(tmux list-panes -t panes:main | wc -l)" -eq 1 ] || fail "host panes must close with the run"
! tmux show-options -w -t panes:main | grep -q pane-border || fail "the window's borders must be restored"
echo "ok   shows all hosts at once in tiled panes"

# a pane without $TMUX stands in for a plain terminal
rm "$tmp/rc"
tmux new-session -d -s plain "env -u TMUX bash '$script' --tmux good-a bad-a; echo \$? >'$tmp/rc'; sleep 60"
wait_for "its own session" 'tmux capture-pane -p -t rebuild-all:all 2>/dev/null | grep -q "enter to close"'
tmux send-keys -t rebuild-all:all Enter
wait_for "the exit code from the session" '[ -s "$tmp/rc" ]'
out=$(cat "$tmp/rc")
[ "$out" = 1 ] || fail "a plain terminal must get the exit code"
! tmux has-session -t =rebuild-all 2>/dev/null || fail "the session must end with the run"
echo "ok   starts its own session from a plain terminal"

tmux new-session -d -s finished "env -u TMUX bash '$script' --tmux good-a; sleep 60"
wait_for "the finished run" 'tmux capture-pane -p -t rebuild-all:all 2>/dev/null | grep -q "enter to close"'
tmux detach-client -s =rebuild-all
wait_for "the finished session to be cleaned up" '! tmux has-session -t =rebuild-all 2>/dev/null'
echo "ok   detaching from a finished run leaves no session behind"

tmux new-session -d -s detached "env -u TMUX bash '$script' --tmux slow-a; sleep 60"
wait_for "the running deploy" 'tmux capture-pane -p -t rebuild-all:all 2>/dev/null | grep -q "args: slow-a"'
tmux detach-client -s =rebuild-all
wait_for "how to get back" 'tmux capture-pane -p -t detached | grep -q "tmux attach -t rebuild-all"'
tmux has-session -t =rebuild-all || fail "detaching must leave the deploys running"
echo "ok   keeps deploying after detaching"
