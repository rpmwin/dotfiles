#!/usr/bin/env bash
# Claude Code statusline: one plain row.
IFS=$'\x1f' read -r dir model ctx h5 d7 < <(jq -r '[
  (.workspace.current_dir // .cwd // "?"),
  (.model.display_name // "?"),
  (.context_window.used_percentage // 0 | floor),
  (.rate_limits.five_hour.used_percentage // "" | if . == "" then . else floor end),
  (.rate_limits.seven_day.used_percentage // "" | if . == "" then . else floor end)
] | map(tostring) | join("\u001f")')

branch=$(git -C "$dir" branch --show-current 2>/dev/null)
if [ -n "$branch" ]; then
  [ -n "$(git --no-optional-locks -C "$dir" status --porcelain 2>/dev/null)" ] && branch="$branch*"
  read -r behind ahead < <(git -C "$dir" rev-list --left-right --count '@{u}...HEAD' 2>/dev/null)
  [ "${ahead:-0}" -gt 0 ] && branch="$branch +$ahead"
  [ "${behind:-0}" -gt 0 ] && branch="$branch -$behind"
fi

short=${dir/#"$HOME"/\~}
printf '%s%s | %s | ctx %s%%%s' "$short" "${branch:+  $branch}" "$model" "$ctx" "${h5:+ | 5h $h5%}${d7:+ | 7d $d7%}"
