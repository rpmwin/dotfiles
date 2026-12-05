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
used=$(tail -n 300 "$transcript" | jq -rR 'fromjson? |
  if .subtype == "compact_boundary" then 0
  elif .type == "assistant" and (.isSidechain | not) and .message.usage then
    .message.usage | (.input_tokens // 0) + (.cache_read_input_tokens // 0)
      + (.cache_creation_input_tokens // 0)
  else empty end' 2>/dev/null | tail -n 1)
if [[ ${used:-0} -gt 100000 ]]; then
  echo "Context over 100k: save state to the track file, then ask the owner to run /clear."
fi
exit 0
