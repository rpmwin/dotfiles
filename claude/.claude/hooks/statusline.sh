#!/usr/bin/env bash
# Claude Code statusline: folder, git branch (* = uncommitted), model, context used.
IFS=$'\t' read -r dir model ctx < <(jq -r '[
  (.workspace.current_dir // .cwd // "?"),
  (.model.display_name // "?"),
  (.context_window.used_percentage // 0 | floor)
] | @tsv')

branch=$(git -C "$dir" branch --show-current 2>/dev/null)
[ -n "$branch" ] && [ -n "$(git --no-optional-locks -C "$dir" status --porcelain 2>/dev/null)" ] && branch="$branch*"

short=${dir/#"$HOME"\//}
printf '%s%s  %s  ctx %s%%' "$short" "${branch:+  $branch}" "$model" "$ctx"
