#!/bin/bash
# UserPromptSubmit hook: remember the named track, warn when the chat is long.
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"
read_input

prompt=$(field prompt)
if [[ -n $sid && $prompt =~ ^[[:space:]]*([A-Za-z0-9_-]+/[A-Za-z0-9_-]+) ]]; then
  track=${BASH_REMATCH[1]}
  [[ -f $WS/tracks/$track.md ]] && echo "$track" >"$CACHE/sessions/$sid.track"
fi

transcript=$(field transcript_path)
[[ -f $transcript ]] || exit 0
# Context size is the input side of the last main-chat reply. A compaction resets it.
read -r used last < <(tail -n 300 "$transcript" | jq -rR 'fromjson? |
  if .subtype == "compact_boundary" then "0 0"
  elif .type == "assistant" and (.isSidechain | not) and .message.usage then
    "\(.message.usage | (.input_tokens // 0) + (.cache_read_input_tokens // 0)
      + (.cache_creation_input_tokens // 0)) \(
      (.timestamp // "" | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601?) // 0)"
  else empty end' 2>/dev/null | tail -n 1)

# systemMessage reaches the owner; additionalContext reaches only the model.
warn() { # owner text, model text
  jq -n --arg u "$1" --arg m "$2" '{systemMessage: $u, hookSpecificOutput:
    {hookEventName: "UserPromptSubmit", additionalContext: $m}}'
  exit 0
}
if [[ ${used:-0} -gt 100000 ]]; then
  warn "Context is $((used / 1000))k. Run /clear before the next task." \
    "Context over 100k: save state to the track file, then ask the owner to run /clear."
fi
if [[ ${used:-0} -gt 50000 && ${last:-0} -gt 0 && $(($(date +%s) - last)) -gt 3600 ]]; then
  warn "Chat idle over 1 hour. /clear and start from the track file; resuming re-sends $((used / 1000))k." \
    "Chat idle over 1 hour: suggest /clear and a fresh start from the track file."
fi
exit 0
