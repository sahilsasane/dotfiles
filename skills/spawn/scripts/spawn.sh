#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: spawn.sh open codex|claude [--split right|left|above|below] [--tab] [--block ID] < task" >&2
  echo "       spawn.sh wait DIR" >&2
  exit 2
}

wait_for_answer() {
  local dir="$1" tries=0
  while [[ ! -s "$dir/answer.md" ]]; do
    if [[ -s "$dir/pid" ]]; then
      kill -0 "$(<"$dir/pid")" 2>/dev/null || return 1
    elif ((++tries > 15)); then
      return 1
    fi
    sleep 2
  done
  sleep 1
}

open_agent() {
  local agent="${1:-}" split=right tab= block="${REX_BLOCK:-}"
  [[ "$agent" == codex || "$agent" == claude ]] || usage
  shift
  while (($#)); do
    case "$1" in
      --split) split="${2:?}"; shift 2 ;;
      --block) block="${2:?}"; shift 2 ;;
      --tab) tab=1; shift ;;
      *) usage ;;
    esac
  done
  [[ -n "$block" ]] || { echo "Pass --block with your own Rex pane ID" >&2; exit 2; }

  local dir binary self
  binary="$(command -v "$agent")"
  self="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/spawn.sh"
  dir="$(mktemp -d /tmp/agent-spawn.XXXXXX)"
  cat > "$dir/task.md"
  [[ -s "$dir/task.md" ]] || { echo "The task is empty" >&2; exit 2; }

  local place=(--split "$split" -b "$block")
  [[ -z "$tab" ]] || place=(-s "$block")
  rex run "${place[@]}" --focus=false --label "$agent" -c "$PWD" --json -- \
    bash "$self" child "$dir" "$binary" "${CODEX_THREAD_ID:-}" > "$dir/pane.json"
  echo "dir: $dir"
  echo "pane: $(jq -r '.block_ids[0]' "$dir/pane.json")"
}

notify_codex() {
  local dir="$1" thread="$2" message
  if wait_for_answer "$dir"; then
    message="The agent you spawned has finished. Read $dir/answer.md and continue."
  else
    message="The agent you spawned closed without an answer. Its task was $dir/task.md."
  fi
  codex queue --thread "$thread" --message "$message"
}

run_child() {
  local dir="$1" binary="$2" thread="$3"
  echo $$ > "$dir/pid"
  if [[ -n "$thread" ]]; then
    perl -MPOSIX -e 'POSIX::setsid(); exec @ARGV' bash "$0" notify "$dir" "$thread" \
      < /dev/null > "$dir/notify.log" 2>&1 &
  fi
  exec "$binary" "Read $dir/task.md and do that task. Another agent is waiting for the result, so when you finish, write your complete final answer to $dir/answer.md. Do not spawn other agents in Rex panes."
}

command="${1:-}"
shift || usage
case "$command" in
  open) open_agent "$@" ;;
  wait)
    if wait_for_answer "${1:?}"; then
      cat "$1/answer.md"
    else
      echo "The agent closed without an answer. Its task was $1/task.md." >&2
      exit 1
    fi
    ;;
  child) run_child "$@" ;;
  notify) notify_codex "$@" ;;
  *) usage ;;
esac
