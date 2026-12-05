#!/usr/bin/env bash
# Claude Code statusline: two rows, each split to the left and right edges.
input=$(cat)

# Saved for the weekly improvement run's usage gate.
cache=${CLAUDE_CACHE_DIR:-$HOME/.cache/claude}
if jq -e '.rate_limits' <<<"$input" >/dev/null 2>&1; then
  mkdir -p "$cache"
  jq -c '{saved_at: (now | floor), rate_limits}' <<<"$input" >"$cache/usage.json.$$" &&
    mv "$cache/usage.json.$$" "$cache/usage.json"
fi

IFS=$'\x1f' read -r dir model effort ctx used size cost ms added removed h5 d7 r5 r7 < <(jq -r '[
  (.workspace.current_dir // .cwd // "?"),
  (.model.display_name // "?"),
  (.effort.level // ""),
  (.context_window.used_percentage // 0 | floor),
  ((.context_window.total_input_tokens // 0) / 1000 | floor),
  ((.context_window.context_window_size // 0) / 1000 | floor),
  (.cost.total_cost_usd // 0),
  (.cost.total_duration_ms // 0 | floor),
  (.cost.total_lines_added // 0),
  (.cost.total_lines_removed // 0),
  (.rate_limits.five_hour.used_percentage // "" | if . == "" then . else floor end),
  (.rate_limits.seven_day.used_percentage // "" | if . == "" then . else floor end),
  (.rate_limits.five_hour.resets_at // "" | if . == "" then . else strflocaltime("%H:%M") end),
  (.rate_limits.seven_day.resets_at // "" | if . == "" then . else strflocaltime("%a %H:%M") end)
] | map(tostring) | join("\u001f")' <<<"$input")

branch=$(git -C "$dir" branch --show-current 2>/dev/null)
if [ -n "$branch" ]; then
  [ -n "$(git --no-optional-locks -C "$dir" status --porcelain 2>/dev/null)" ] && branch="$branch*"
  read -r behind ahead < <(git -C "$dir" rev-list --left-right --count '@{u}...HEAD' 2>/dev/null)
  [ "${ahead:-0}" -gt 0 ] && branch="$branch +$ahead"
  [ "${behind:-0}" -gt 0 ] && branch="$branch -$behind"
fi

# Claude Code sets COLUMNS; it truncates rows closer than 4 columns to the edge.
width=$(( ${COLUMNS:-80} - 4 ))

row() { # left, left color, right
  local gap=$(( width - ${#1} - ${#3} ))
  [ "$gap" -lt 2 ] && gap=2
  printf '\033[%sm%s\033[0m%*s\033[2m%s\033[0m\n' "$2" "$1" "$gap" '' "$3"
}

short=${dir/#"$HOME"/\~}
row "$short${branch:+  $branch}" 36 "$model${effort:+ | $effort}"

color=2
[ "$ctx" -ge 60 ] && color=33
[ "$ctx" -ge 85 ] && color=31

stats=$(LC_ALL=C printf '$%.2f | %dm | +%s -%s' "$cost" "$(( ms / 60000 ))" "$added" "$removed")
row "context $ctx% used (${used}k of ${size}k)" "$color" "$stats${h5:+ | 5h limit $h5%${r5:+ resets $r5}}${d7:+ | week $d7%${r7:+ resets $r7}}"
