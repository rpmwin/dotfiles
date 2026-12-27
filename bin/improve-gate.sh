#!/bin/bash
# Weekly improvement run: a usage gate, then a headless Claude run, then a draft notebook PR.
# dotfiles is public: its changes stay on a local branch until the owner pushes them.
# Usage: improve-gate.sh               print "run" or "skip: <reason>", change nothing
#        improve-gate.sh --run         run if the gate passes (launchd)
#        improve-gate.sh --run --force run without the gate (manual run)
#        improve-gate.sh --self-test
set -euo pipefail

PATH="$PATH:$HOME/.local/bin:/opt/homebrew/bin"
here=$(cd "$(dirname "$0")" && pwd)
DOTFILES=${DOTFILES_DIR:-$(dirname "$here")}
WS=${WORKSPACE_DIR:-$HOME/dev/notebook}
CACHE=${CLAUDE_CACHE_DIR:-$HOME/.cache/claude}
week=$(date +%G-W%V)

on_power() { [[ $(pmset -g batt) == *"'AC Power'"* ]]; }

# The Chrome bridge stays up without a session, so it does not count.
session_open() {
  ps -axo args= | awk '{ n = split($1, p, "/") } p[n] == "claude" && !/--chrome-native-host/ { f = 1 } END { exit !f }'
}

gate() {
  local now saved resets used
  now=$(date +%s)
  read -r saved resets used < <(jq -r '[.saved_at, .rate_limits.seven_day.resets_at,
    (.rate_limits.seven_day.used_percentage | floor)] | map(numbers) | select(length == 3) | @tsv' \
    "$CACHE/usage.json" 2>/dev/null) || { echo "skip: no usable usage.json"; return 1; }
  ((now - saved < 86400)) || { echo "skip: usage.json is older than 24 hours"; return 1; }
  ((resets > now && resets - now < 86400)) || { echo "skip: weekly limit does not reset in the next 24 hours"; return 1; }
  ((used < 70)) || { echo "skip: weekly use is ${used}%, limit 70%"; return 1; }
  [[ $(cat "$CACHE/improve-last-run" 2>/dev/null) != "$week" ]] || { echo "skip: already ran in $week"; return 1; }
  on_power || { echo "skip: on battery"; return 1; }
  ! session_open || { echo "skip: a Claude session is open"; return 1; }
  echo run
}

changed() { [[ -n $(git -C "$1" status --porcelain) ]]; }

# Commit every changed file by name. Hooks come from the trusted checkout, not the edited worktree.
commit() { # dir, subject
  git -C "$1" ls-files -z --modified --others --deleted --exclude-standard |
    (cd "$1" && xargs -0 git add --)
  git -C "$1" -c core.hooksPath="$DOTFILES/hooks" commit -q -m "$2"
}

open_pr() { # dir, body file; prints the PR link
  local body=$2
  [[ -s $body ]] || { body=$run/pr-default.md; echo "Weekly improvement run $week. No description was written." >"$body"; }
  git -C "$1" push -q -u origin "improve/$week" >&2
  (cd "$1" && gh pr create --draft --head "improve/$week" --title "chore: weekly improvement $week" --body-file "$body")
}

improve() {
  local run=$CACHE/improve/$week nb df link=none repo
  nb=$run/notebook df=$run/dotfiles
  git -C "$WS" fetch -q origin
  git -C "$DOTFILES" fetch -q origin
  git -C "$WS" cat-file -e origin/main:RUN-improve.md
  mkdir -p "$run"
  # Marked before the run, so a failing run does not repeat every night.
  echo "$week" >"$CACHE/improve-last-run"
  git -C "$WS" worktree add -q -b "improve/$week" "$nb" origin/main
  git -C "$DOTFILES" worktree add -q -b "improve/$week" "$df" origin/main

  mkdir -p "$nb/archive/reports/tokens"
  { printf '# Tokens %s\n\n```\n' "$week"; "$here/tokens.sh"; echo '```'; } >"$nb/archive/reports/tokens/$week.md"
  {
    echo "## State lint"
    python3 -I "$here/state_lint.py" --all --root "$nb" 2>&1 || true
    echo "## Sizes in bytes"
    (cd "$run" && find notebook dotfiles/claude/.claude \( -name CLAUDE.md -o -name AGENTS.md -o -path '*/rules/*.md' -o -path 'notebook/tracks/*.md' \) -exec wc -c {} +)
  } >"$run/inputs.md"

  # No shell, web or MCP tools: this script does all git and gh work.
  # WORKSPACE_DIR cannot exist or be written, so the state hooks run no git there.
  {
    cat "$nb/RUN-improve.md"
    printf '\nWeek: %s\nRun folder: %s\n' "$week" "$run"
  } | (cd "$nb" && WORKSPACE_DIR=/dev/null timeout 1800 claude -p \
    --model sonnet --effort medium --permission-mode dontAsk \
    --tools Read,Edit,Write,Glob,Grep \
    --allowedTools "Read(/$run/**)" "Edit(/$run/**)" \
    --disallowedTools "Edit(/$run/**/.git)" "Edit(/$run/**/.git/**)" "Read(~/dev/**)" "Read(~/dotfiles/**)" "Read(//Users/Shared/**)" \
    --add-dir "$run" --strict-mcp-config --no-chrome) 2>&1 | tee "$run/claude.log"

  if changed "$df"; then
    commit "$df" "chore: weekly improvement $week"
    link="dotfiles branch improve/$week"
    [[ -s $run/pr-dotfiles.md ]] || echo "Weekly improvement run $week." >"$run/pr-dotfiles.md"
    cat >>"$run/pr-notebook.md" <<MD

## dotfiles (not pushed)
Read the diff and the PR body first: the repo is public.

\`\`\`
git -C $DOTFILES diff origin/main...improve/$week
cat $run/pr-dotfiles.md
git -C $DOTFILES push -u origin improve/$week
gh pr create -R rpmwin/dotfiles --draft --head improve/$week --title "chore: weekly improvement $week" --body-file $run/pr-dotfiles.md
\`\`\`
MD
  fi
  if changed "$nb"; then
    [[ ! -f $nb/knowledge/lessons/done.md ]] || sed -i.bak "s|DOTFILES_PR|$link|g" "$nb/knowledge/lessons/done.md"
    rm -f "$nb/knowledge/lessons/done.md.bak"
    commit "$nb" "chore: weekly improvement $week"
    link=$(open_pr "$nb" "$run/pr-notebook.md")
    echo "$link"
    if grep -q NOTEBOOK_PR "$nb/knowledge/lessons/done.md" 2>/dev/null; then
      sed -i.bak "s|NOTEBOOK_PR|$link|g" "$nb/knowledge/lessons/done.md"
      rm -f "$nb/knowledge/lessons/done.md.bak"
      commit "$nb" "docs(lessons): add pr link"
      git -C "$nb" push -q
    fi
  fi
  for repo in "$WS:$nb" "$DOTFILES:$df"; do
    git -C "${repo%%:*}" worktree remove "${repo#*:}"
  done
}

self_test() {
  local now failed=0
  CACHE=$(mktemp -d)
  now=$(date +%s)
  on_power() { true; }
  session_open() { false; }
  expect() { # wanted output pattern, saved_at, resets_at, used
    local got
    printf '{"saved_at":%s,"rate_limits":{"seven_day":{"resets_at":%s,"used_percentage":%s}}}' "$2" "$3" "$4" >"$CACHE/usage.json"
    got=$(gate) || true
    # shellcheck disable=SC2053  # $1 is a pattern
    [[ $got == $1 ]] || { echo "FAIL: wanted '$1', got '$got'"; failed=1; }
  }
  expect run "$now" $((now + 3600)) 22.5
  expect "*older than*" $((now - 90000)) $((now + 3600)) 22
  expect "*does not reset*" "$now" $((now + 172800)) 22
  expect "*does not reset*" "$now" $((now - 60)) 22
  expect "*use is 70%*" "$now" $((now + 3600)) 70
  expect "*no usable*" "$now" null 22
  echo "$week" >"$CACHE/improve-last-run"
  expect "*already ran*" "$now" $((now + 3600)) 22
  rm "$CACHE/improve-last-run"
  on_power() { false; }
  expect "*on battery*" "$now" $((now + 3600)) 22
  on_power() { true; }
  session_open() { true; }
  expect "*session is open*" "$now" $((now + 3600)) 22
  rm -rf "$CACHE"
  ((failed == 0)) && echo "self-test passed"
}

case "$*" in
  "") gate || true ;;
  --run) if gate; then improve; fi ;;
  "--run --force") improve ;;
  --self-test) self_test ;;
  *) sed -n '3,6p' "$0" >&2; exit 2 ;;
esac
