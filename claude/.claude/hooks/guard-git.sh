#!/bin/bash
# PreToolUse hook for Bash, wired with "if": "Bash(git *)".
# The owner must approve: a commit on main or master, a push to main or
# master, and any force push. The one exception is rpmwin/notebook, which
# may commit and push straight to main (never force push).
# It prints an "ask" decision for those. It denies a commit only when
# state_lint.py finds errors in the state files going into it.
input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
dir=$(jq -r '.cwd // empty' <<<"$input")
dir=${dir:-$PWD}

# Find the repo the command acts on: `git -C <dir>` wins, then a leading `cd <dir>`.
# shortcut: only the first `cd` or `-C` is read; enough for one-repo commands.
if [[ $cmd =~ git[[:space:]]+-C[[:space:]]+([^[:space:];&|]+) ]]; then
  target=${BASH_REMATCH[1]}
elif [[ $cmd =~ (^|[;&|][[:space:]]*)cd[[:space:]]+([^[:space:];&|]+) ]]; then
  target=${BASH_REMATCH[2]}
fi
if [[ -n $target ]]; then
  target=${target//\"/}
  target=${target//\'/}
  target=${target/#\~/$HOME}
  [[ $target == /* ]] || target="$dir/$target"
  dir=$target
fi

branch=$(git -C "$dir" branch --show-current 2>/dev/null)
origin=$(git -C "$dir" remote get-url origin 2>/dev/null)
on_main=false
[[ $branch == main || $branch == master ]] && on_main=true
notebook=false
[[ $origin =~ github\.com[:/]rpmwin/notebook(\.git)?$ ]] && notebook=true

is_commit=false
grep -qE 'git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+commit' <<<"$cmd" && is_commit=true

decide() { # decision, reason
  jq -n --arg d "$1" --arg r "$2" \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: $d, permissionDecisionReason: $r}}'
  exit 0
}

if $is_commit && top=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null); then
  lint=${STATE_LINT:-$(dirname "$(readlink -f "$0")")/../../../bin/state_lint.py}
  files=$(git -C "$top" -c core.quotePath=false diff --cached --name-only --no-renames)
  # `git add x && git commit` and `commit -a` have nothing staged yet.
  # shortcut: then every changed file is linted, not only the ones added.
  if grep -qE 'git[^;&|]*[[:space:]](add[[:space:]]|commit[^;&|]*[[:space:]](-[a-zA-Z]*a|--all))' <<<"$cmd"; then
    files+=$'\n'$(git -C "$top" -c core.quotePath=false status --porcelain --no-renames -uall | cut -c4-)
  fi
  paths=()
  while IFS= read -r f; do [[ -n $f ]] && paths+=("$top/$f"); done < <(sort -u <<<"$files")
  if [[ ${#paths[@]} -gt 0 ]]; then
    errors=$(python3 -I "$lint" "${paths[@]}" 2>/dev/null)
    status=$?
    # Only real findings block. A crash of the lint fails open.
    if [[ $status -eq 1 && -n $errors ]]; then
      decide deny "State lint failed. Fix, then commit again:
$(head -n 20 <<<"$errors")"
    elif [[ $status -ne 0 ]]; then
      echo "guard-git: state lint did not run (exit $status)" >&2
    fi
  fi
fi

reason=""
if grep -qE 'git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+push' <<<"$cmd"; then
  if grep -qE 'push.*([[:space:]]--force|[[:space:]]-f([[:space:]]|$)|--force-with-lease|[[:space:]]\+)' <<<"$cmd"; then
    reason="force push"
  elif ! $notebook && { grep -qE 'push.*[[:space:]:](main|master)([[:space:]]|$)' <<<"$cmd" || $on_main; }; then
    reason="push to the default branch"
  fi
elif $is_commit && $on_main && ! $notebook; then
  reason="commit on $branch"
fi

[[ -z $reason ]] && exit 0
decide ask "Git rule: $reason needs the owner's approval."
