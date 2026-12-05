#!/bin/bash
# PreToolUse hook for Bash, wired with "if": "Bash(git *)".
# The owner must approve: a commit on main or master, a push to main or
# master, and any force push. The one exception is rpmwin/notebook, which
# may commit and push straight to main (never force push).
# It prints an "ask" decision and never blocks on its own.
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

reason=""
if grep -qE 'git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+push' <<<"$cmd"; then
  if grep -qE 'push.*([[:space:]]--force|[[:space:]]-f([[:space:]]|$)|--force-with-lease|[[:space:]]\+)' <<<"$cmd"; then
    reason="force push"
  elif ! $notebook && { grep -qE 'push.*[[:space:]:](main|master)([[:space:]]|$)' <<<"$cmd" || $on_main; }; then
    reason="push to the default branch"
  fi
elif grep -qE 'git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+commit' <<<"$cmd" && $on_main && ! $notebook; then
  reason="commit on $branch"
fi

[[ -z $reason ]] && exit 0
jq -n --arg r "Git rule: $reason needs the owner's approval." \
  '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $r}}'
