#!/usr/bin/env bash
# Runs `just <host>` for every given host in parallel and reports which ones failed.
# usage: rebuild-all.sh [--force] [--tmux] [--jobs N] <host>...
set -euo pipefail
args=("$@")

force="" use_tmux="" jobs=0 # parallel reads 0 as no limit
while [ $# -gt 0 ]; do
  case $1 in
    --force) force=--force ;;
    --tmux) use_tmux=1 ;;
    --jobs) jobs=${2:?--jobs needs a number}; shift ;;
    -*) echo "unknown option: $1" >&2; exit 2 ;;
    *) break ;;
  esac
  shift
done
[ $# -gt 0 ] || { echo "usage: $0 [--force] [--tmux] [--jobs N] <host>..." >&2; exit 2; }

# Outside tmux, start a session that runs this same script. Detaching leaves the deploys running in it.
if [ -n "$use_tmux" ] && [ -z "${TMUX:-}" ]; then
  session=rebuild-all
  status=$(mktemp)
  # a tmux server that is already running has its own PATH
  tmux new-session -s "$session" -n all -c "$PWD" -e "PATH=$PATH" -e "REBUILD_STATUS=$status" \
    bash "$0" "${args[@]}"
  if [ -s "$status" ]; then
    rc=$(cat "$status")
    rm -f "$status"
    # detaching from a finished run would leave its session blocking the next one
    tmux kill-session -t "=$session" 2>/dev/null || true
    exit "$rc"
  fi
  if tmux has-session -t "=$session" 2>/dev/null; then
    echo "still deploying, reopen with: tmux attach -t $session" >&2
  else
    echo "stopped before every host was done" >&2
  fi
  exit 1
fi

logs=$(mktemp -d)
windows=()
close_windows() {
  local window
  for window in ${windows[@]+"${windows[@]}"}; do tmux kill-window -t "$window" 2>/dev/null || true; done
}
trap close_windows EXIT

if [ -n "$use_tmux" ]; then
  # The windows only follow the logs, so closing one never kills a deploy.
  for host in "$@"; do
    : >"$logs/$host.log"
    window=$(tmux new-window -d -P -F '#{window_id}' -n "$host" tail -n +1 -f "$logs/$host.log")
    windows+=("$window")
    echo "$window" >"$logs/$host.window"
  done
fi

deploy() {
  local host=$1 rc=0 result=ok
  # shellcheck disable=SC2086 # an empty $force must not become an argument
  just "$host" $force 2>&1 | tee "$logs/$host.log" || rc=$?
  [ "$rc" -eq 0 ] || result=FAIL
  # the user may have closed the window already
  [ ! -e "$logs/$host.window" ] ||
    tmux rename-window -t "$(cat "$logs/$host.window")" "$result $host" 2>/dev/null || true
  return "$rc"
}
export -f deploy
export force logs

rc=0
PARALLEL_SHELL=$BASH parallel --will-cite --jobs "$jobs" --tag --line-buffer --joblog "$logs/jobs" \
  'set -o pipefail; deploy {}' ::: "$@" </dev/null || rc=1

echo
# joblog columns: 7 is the exit code, 8 the signal, and the command ends with the host
awk 'NR > 1 { print ($7 || $8 ? "FAIL " : "ok   ") $NF }' "$logs/jobs"
if [ "$rc" -eq 0 ]; then rm -r "$logs"; else echo "logs: $logs"; fi

[ -z "${REBUILD_STATUS:-}" ] || echo "$rc" >"$REBUILD_STATUS"
[ -z "$use_tmux" ] || read -rp "press enter to close the host windows " || true
exit "$rc"
