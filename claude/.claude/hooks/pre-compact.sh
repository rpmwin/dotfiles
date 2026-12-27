#!/bin/bash
# PreCompact hook: stdout is used as instructions for the summary (max 10,000 chars).
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"
read_input
track=$(cat "$CACHE/sessions/$sid.track" 2>/dev/null)
cat <<EOF
The next context has only this summary, so losing a detail costs more than a longer summary. Cover the whole conversation evenly, early parts included. Keep:
1. Goal: what the owner asked for, in their words, and how it changed.
2. Owner rules: every constraint, preference, correction and approval, with its exact scope. Quote the ones still in force.
3. Decisions: each one with its reason, and the options rejected with why.
4. Exact values: file paths, commands, names, versions, numbers, IDs, URLs, settings, error text. Copy them, do not paraphrase.
5. Work state: done, half done, not started. Files changed, branches, worktrees, PRs, background tasks.
6. Failed attempts, with the error and the cause.
7. Facts found, each marked as verified (and how) or assumed.
8. Open questions and what is waiting on the owner.
9. The exact next step.
Also keep: track name${track:+ ($track)}, unsaved Status and Next items.
Drop: raw command output already understood, repeated reads, greetings. Never write out secrets.
EOF
