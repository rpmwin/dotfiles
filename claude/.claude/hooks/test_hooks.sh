#!/bin/bash
# Self-test: feed sample JSON to each hook and check the output.
# Everything runs in a temp folder; nothing real is read or changed.
hooks=$(cd "$(dirname "$0")" && pwd -P)
tmp=$(mktemp -d) && tmp=$(cd "$tmp" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp/home GIT_CONFIG_NOSYSTEM=1
export WORKSPACE_DIR=$HOME/ws CLAUDE_CACHE_DIR=$tmp/cache
export STATE_LINT=$hooks/../../../bin/state_lint.py
unset XDG_CONFIG_HOME
mkdir -p "$HOME"
git config --global user.email test@example.com
git config --global user.name test
git config --global init.defaultBranch main

failures=0
check() { # name, wanted substring ("" means no output), actual
  if [[ (-z $2 && -z $3) || (-n $2 && $3 == *"$2"*) ]]; then return; fi
  echo "FAIL $1: wanted '${2:-nothing}', got '$3'"
  failures=$((failures + 1))
}
run() { # hook, json
  bash "$hooks/$1" <<<"$2" 2>&1
}
json() { # cwd, extra jq object
  local extra=$2
  [[ -n $extra ]] || extra='{}'
  jq -nc --arg c "$1" "{session_id: \"s1\", cwd: \$c} + $extra"
}
track() { # updated
  cat >"$WORKSPACE_DIR/tracks/demo/main.md" <<T
---
track: demo/main
project: demo
status: active
updated: $1
device: m5-air
---

## Purpose
A sample.

## Owns
- src/

## Status
- 2026-12-05 It works.

## Next
1. Owner: look.

## Inbox
- 2026-12-05T18:10+05:30 from demo/other: a fact.

## Log
T
}

mkdir -p "$WORKSPACE_DIR"/{conventions,devices,tracks/demo} "$HOME/demo/sub" "$HOME/plain"
echo "# State files" >"$WORKSPACE_DIR/conventions/state-files.md"
echo "# m5-air" >"$WORKSPACE_DIR/devices/m5-air.md"
printf '# Map\n\n## demo\n- area: personal\n- repo: x\n- path: ~/demo\n- tracks: main\n' >"$WORKSPACE_DIR/MAP.md"
track 2026-01-01T10:00+05:30
git init -q --bare "$tmp/remote.git"
git -C "$WORKSPACE_DIR" init -q
git -C "$WORKSPACE_DIR" add -- .
git -C "$WORKSPACE_DIR" commit -qm init
git -C "$WORKSPACE_DIR" remote add origin "$tmp/remote.git"
git -C "$WORKSPACE_DIR" push -qu origin main
git -C "$HOME/demo" init -q
git -C "$HOME/demo" commit -qm old --allow-empty

# session-start
line="- demo/main [active, 2026-01-01T10:00+05:30, inbox 1] next: 1. Owner: look."
check "start in project" "$line" "$(run session-start.sh "$(json "$HOME/demo/sub")")"
git -C "$HOME/demo" worktree add -q "$tmp/wt" -b side
check "start in worktree" "$line" "$(run session-start.sh "$(json "$tmp/wt")")"
check "start in workspace" "demo (main; inbox 1)" "$(run session-start.sh "$(json "$WORKSPACE_DIR")")"
check "start elsewhere" "matches this folder" "$(run session-start.sh "$(json "$HOME/plain")")"
echo "old problem" >"$CLAUDE_CACHE_DIR/session-end-warning"
check "start shows warning" "old problem" "$(run session-start.sh "$(json "$HOME/plain")")"

# prompt-check and pre-compact
usage() { printf '{"type":"assistant","message":{"usage":{"input_tokens":1,"cache_read_input_tokens":%s}}}\n' "$1"; }
usage 50000 >"$tmp/t.jsonl"
extra="{transcript_path: \"$tmp/t.jsonl\", prompt: \"demo/main: go\"}"
check "short chat" "" "$(run prompt-check.sh "$(json "$HOME/demo" "$extra")")"
usage 120000 >>"$tmp/t.jsonl"
check "long chat" "Context over 100k" "$(run prompt-check.sh "$(json "$HOME/demo" "$extra")")"
check "long chat tells owner" "systemMessage" "$(run prompt-check.sh "$(json "$HOME/demo" "$extra")")"
printf '{"type":"assistant","timestamp":"2026-01-01T00:00:00.123Z","message":{"usage":{"cache_read_input_tokens":60000}}}\n' >>"$tmp/t.jsonl"
check "idle chat" "idle over 1 hour" "$(run prompt-check.sh "$(json "$HOME/demo" "$extra")")"
echo '{"type":"system","subtype":"compact_boundary"}' >>"$tmp/t.jsonl"
check "after compaction" "" "$(run prompt-check.sh "$(json "$HOME/demo" "$extra")")"
check "pre-compact" "Keep: track name (demo/main)" "$(run pre-compact.sh "$(json "$HOME/demo")")"

# stop-check
echo 1000000000 >"$CLAUDE_CACHE_DIR/sessions/s1.start"
git -C "$HOME/demo" commit -qm work --allow-empty
check "stop when hook active" "" "$(run stop-check.sh "$(json "$HOME/demo" '{stop_hook_active: true}')")"
check "stop stale" "Update demo/main Status" "$(run stop-check.sh "$(json "$HOME/demo")")"
check "stop blocks once" "" "$(run stop-check.sh "$(json "$HOME/demo")")"
rm "$CLAUDE_CACHE_DIR/sessions/s1.blocked"
track "$(TZ=UTC-5:30 date +%Y-%m-%dT%H:%M)+05:30"
check "stop fresh" "" "$(run stop-check.sh "$(json "$HOME/demo")")"
track 2026-01-01T10:00+05:30
date +%s | awk '{print $1 + 100}' >"$CLAUDE_CACHE_DIR/sessions/s1.start"
check "stop without new commit" "" "$(run stop-check.sh "$(json "$HOME/demo")")"

# guard-git
commit() { run guard-git.sh "$(json "$1" "{tool_input: {command: \"$2\"}}")"; }
check "guard asks on main" '"ask"' "$(commit "$HOME/demo" "git commit -m x")"
check "guard asks on force push" "force push" "$(commit "$HOME/demo" "git push --force")"
git -C "$WORKSPACE_DIR" remote set-url origin git@github.com:rpmwin/notebook.git
check "guard clean commit" "" "$(commit "$WORKSPACE_DIR" "git commit -m x")"
echo "- broken" >>"$WORKSPACE_DIR/tracks/demo/main.md"
check "guard add and commit" '"deny"' "$(commit "$WORKSPACE_DIR" "git add tracks && git commit -m x")"
git -C "$WORKSPACE_DIR" add -- tracks
check "guard staged" "State lint failed" "$(commit "$tmp" "git -C $WORKSPACE_DIR commit -m x")"
check "guard broken lint fails open" "did not run" "$(STATE_LINT=$tmp/none.py commit "$WORKSPACE_DIR" "git commit -m x")"
git -C "$WORKSPACE_DIR" remote set-url origin "$tmp/remote.git"

# session-end
subject() { git -C "$tmp/remote.git" log -1 --format=%s main; }
end() { rm -f "$CLAUDE_CACHE_DIR/session-end-warning"; run session-end.sh "$(json "$HOME/demo")"; cat "$CLAUDE_CACHE_DIR/session-end-warning" 2>/dev/null; }
check "end bad state" "state lint failed" "$(end)"
check "end bad state not pushed" "init" "$(subject)"
track 2026-02-01T10:00+05:30
echo note >"$WORKSPACE_DIR/note.md"
check "end other file" "non-state file" "$(end)"
rm "$WORKSPACE_DIR/note.md"
check "end autosave" "" "$(end)"
check "end pushed" "chore(state): autosave" "$(subject)"

# statusline
out=$(run statusline.sh "$(json "$HOME/plain" '{rate_limits: {five_hour: {used_percentage: 12}}}')")
check "statusline shows limit" "5h limit 12%" "$out"
check "statusline saves usage" "12" "$(jq -r .rate_limits.five_hour.used_percentage "$CLAUDE_CACHE_DIR/usage.json")"

# every registered hook script exists
settings=$hooks/../settings.json
for name in $(jq -r '.. | .command? // empty' "$settings" | grep -o 'hooks/[a-z-]*\.sh' | sort -u); do
  [[ -f $hooks/${name#hooks/} ]] || check "settings.json" "$name exists" "missing"
done

echo "test_hooks: $failures failures"
[[ $failures -eq 0 ]]
