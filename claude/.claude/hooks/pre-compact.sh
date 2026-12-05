#!/bin/bash
# PreCompact hook: stdout is used as instructions for the summary.
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"
read_input
track=$(cat "$CACHE/sessions/$sid.track" 2>/dev/null)
echo "Keep: track name${track:+ ($track)}, unsaved Status and Next items."
