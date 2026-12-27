# Workspace details

Read this file only when you write state, record a fact or decision, create a track or project, or the owner corrects you.

- The workspace repo is `~/dev/notebook`. `MAP.md` there lists every project and track.
- A hook injects the track list at chat start. The first message SHOULD name a track (`project/track: ...`).
- New fact or decision: MUST write it at once, to your track or another track's Inbox. A settled choice also gets a decision record.
- Owner correction, or a cheaper or safer way: MUST add one line to `knowledge/lessons/inbox.md`.
- "new track X" or "new project Y": copy the template, update `MAP.md` and the project `STATE.md`, commit.
- MUST read the matching file in `docs/conventions/` only when writing state, opening a PR there or changing model settings.
