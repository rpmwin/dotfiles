# Token economy

- MUST read only what the task needs: Grep or Glob first, then Read with `offset` and `limit` on big files.
- Start of a task: MUST read the track file plus the one file it points to before the first reply. Read more only when a step needs it.
- A long answer the owner will reuse (checklist, coaching sheet, plan, anything over 15 lines): MUST write it to a file in the repo (`docs/learn/<topic>.md`) and reply with the path and at most 5 lines.
- MUST NOT re-read a file already in context or just edited.
- MUST cap command output (`| head`, `-q`, `--oneline`, `jq`). MUST NOT dump logs, lockfiles, transcripts or generated files.
- SHOULD prefer text and JSON over screenshots.
- MUST run independent tool calls in one turn, and load all expected deferred tools in one ToolSearch call.
- MUST use a subagent only for a broad, noisy search, never for a known file or symbol. SHOULD give simple subagent work a cheaper model.
- MUST reply with the answer only: no recap of tool output, no restating the question.
- Code in chat: MUST show only changed lines plus 1-2 lines of context.
- Auto memory is off. A new fact or decision MUST go to the notebook (a track, `knowledge/devices/` or `knowledge/lessons/inbox.md`). A rule MUST go in a `CLAUDE.md` or rules file.
- Browser: MUST load the `browser` skill first, search in standard mode, read pages with `get_page_text`. SHOULD take screenshots last, at `scale: 0.5`.
- One job per chat: learn, build, record, package. A learn chat MUST NOT edit files or open PRs.
- Every track file MUST have a `Read first:` line with at most 2 files. A prompt that lists more files: read at most 3, by range.
- Edits: MUST use Edit. A heredoc script only for the same change in 3 or more files.
- Web research: MUST check official docs before search results, MUST send planned searches in one turn, and MUST stop once there is enough to decide. A claim found only in blogs: say so.
