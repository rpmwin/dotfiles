#!/bin/bash
# UserPromptSubmit hook: remember the named track.
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"
read_input

prompt=$(field prompt)
if [[ -n $sid && $prompt =~ ^[[:space:]]*([A-Za-z0-9_-]+/[A-Za-z0-9_-]+) ]]; then
  track=${BASH_REMATCH[1]}
  [[ -f $WS/tracks/$track.md ]] && echo "$track" >"$CACHE/sessions/$sid.track"
fi
exit 0
