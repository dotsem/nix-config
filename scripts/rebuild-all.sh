#!/usr/bin/env bash
# Runs `just <host>` for every given host in parallel and reports which ones failed.
# --recipe "<name> [option]..." runs `just <name> [option]... <host>` instead.
# usage: rebuild-all.sh [--force] [--tmux|--panes] [--jobs N] [--recipe R] <host>...
set -euo pipefail
args=("$@")

force="" view="" recipe="" jobs=0 # parallel reads 0 as no limit
while [ $# -gt 0 ]; do
  case $1 in
    --force) force=--force ;;
    --tmux) view=windows ;;
    --panes) view=panes ;;
    --jobs) jobs=${2:?--jobs needs a number}; shift ;;
    --recipe) recipe=${2:?--recipe needs a recipe}; shift ;;
    -*) echo "unknown option: $1" >&2; exit 2 ;;
    *) break ;;
  esac
  shift
done
[ $# -gt 0 ] || { echo "usage: $0 [--force] [--tmux|--panes] [--jobs N] [--recipe R] <host>..." >&2; exit 2; }

# Outside tmux, start a session that runs this same script. Detaching leaves the deploys running in it.
if [ -n "$view" ] && [ -z "${TMUX:-}" ]; then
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
panes=()
close_panes() {
  local pane
  for pane in ${panes[@]+"${panes[@]}"}; do tmux kill-pane -t "$pane" 2>/dev/null || true; done
  [ "$view" != panes ] || tmux set-option -wu -t "$TMUX_PANE" pane-border-status \; \
    set-option -wu -t "$TMUX_PANE" pane-border-format \; \
    set-option -pu -t "$TMUX_PANE" @host 2>/dev/null || true
}
trap close_panes EXIT

# open_pane <host> <command>... prints the id of the new pane
open_pane() {
  local host=$1 pane
  shift
  if [ "$view" = windows ]; then
    tmux new-window -d -P -F '#{pane_id}' -n "$host" "$@"
    return
  fi
  pane=$(tmux split-window -d -P -F '#{pane_id}' -t "$last_pane" "$@")
  # without tiling after every split, the next one runs out of space
  tmux set-option -p -t "$pane" @host "$host" \; select-layout -t "$TMUX_PANE" tiled
  echo "$pane"
}

if [ "$view" = panes ]; then
  tmux set-option -p -t "$TMUX_PANE" @host "rebuild-all" \; \
    set-option -w -t "$TMUX_PANE" pane-border-status top \; \
    set-option -w -t "$TMUX_PANE" pane-border-format ' #{?#{m:FAIL*,#{@host}},#[fg=red],}#{@host} '
fi
if [ -n "$view" ]; then
  last_pane=$TMUX_PANE # splitting the newest pane keeps the hosts in order
  # The panes only follow the logs, so closing one never kills a deploy.
  for host in "$@"; do
    : >"$logs/$host.log"
    pane=$(open_pane "$host" tail -n +1 -f "$logs/$host.log")
    panes+=("$pane")
    last_pane=$pane
    echo "$pane" >"$logs/$host.pane"
  done
fi

# show_result <host> <result>
show_result() {
  local pane
  [ -e "$logs/$1.pane" ] || return 0
  pane=$(cat "$logs/$1.pane")
  # the user may have closed the pane already
  if [ "$view" = windows ]; then
    tmux rename-window -t "$pane" "$2 $1" 2>/dev/null || true
  else
    tmux set-option -p -t "$pane" @host "$2 $1" 2>/dev/null || true
  fi
}

deploy() {
  local host=$1 rc=0 result=ok
  # shellcheck disable=SC2086 # $recipe holds several words, and empty values must not become arguments
  just $recipe "$host" $force 2>&1 | tee "$logs/$host.log" || rc=$?
  [ "$rc" -eq 0 ] || result=FAIL
  show_result "$host" "$result"
  return "$rc"
}
export -f deploy show_result
export force logs recipe view

exec 3>&1
if [ "$view" = panes ]; then
  exec 3>/dev/null # every log is already on screen
  echo "deploying $# hosts"
fi
rc=0
PARALLEL_SHELL=$BASH parallel --will-cite --jobs "$jobs" --tag --line-buffer --joblog "$logs/jobs" \
  'set -o pipefail; deploy {}' ::: "$@" </dev/null >&3 || rc=1

echo
# joblog columns: 7 is the exit code, 8 the signal, and the command ends with the host
awk 'NR > 1 { print ($7 || $8 ? "FAIL " : "ok   ") $NF }' "$logs/jobs"
if [ "$rc" -eq 0 ]; then rm -r "$logs"; else echo "logs: $logs"; fi

[ -z "${REBUILD_STATUS:-}" ] || echo "$rc" >"$REBUILD_STATUS"
[ -z "$view" ] || read -rp "press enter to close the host logs " || true
exit "$rc"
