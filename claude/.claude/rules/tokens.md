# Token economy

Every line in context is sent again on every turn, so waste adds up.

- MUST read only what the task needs: Grep or Glob first, then Read with `offset` and `limit` on big files.
- Start of a task: MUST read the track file plus the one file it points to, nothing more, before the first reply. Read the next file only when the step needs it.
- A long answer the owner will reuse (a checklist, coaching sheet, plan): MUST write it to a file in the repo and reply with the path and at most 5 lines.
- MUST NOT re-read a file already in context or just edited.
- MUST cap command output (`| head`, `-q`, `--oneline`, `jq`). MUST NOT dump logs, lockfiles, transcripts or generated files.
- SHOULD prefer text and JSON over screenshots.
- MUST run independent tool calls in one turn, and load all expected deferred tools in one ToolSearch call.
- MUST use a subagent only for a broad, noisy search, never for a known file or symbol. SHOULD give simple subagent work a cheaper model.
- MUST reply with the answer only: no recap of tool output, no restating the question.
- Code in chat: MUST show only changed lines plus 1-2 lines of context.
- Auto memory is off. A new fact or decision MUST go to the notebook (a track, `devices/` or `lessons/inbox.md`). A rule MUST go in a `CLAUDE.md` or rules file.
- SHOULD tell the owner to `/clear` when the topic changes, or to `/compact` (saying what to keep) when context is large mid-task.
- Browser: MUST search in standard mode first.
- Browser: MUST read pages with `get_page_text`.
- Browser: SHOULD take screenshots last, at `scale: 0.5`.
- Browser: MUST load the `browser` skill before web page work.

## Chat system

- One job per chat: learn, build, record, package. A learn chat MUST NOT edit files or open PRs.
- Every track file MUST have a `Read first:` line with at most 2 files. The next chat reads those and nothing else before its first reply. A prompt that lists more files: read at most 3, by range.
- An answer over 15 lines MUST go to a file (`docs/learn/<topic>.md` in the repo) and the reply is the path plus at most 5 lines.
- Edits: MUST use Edit. A script in a heredoc only for the same change in 3 or more files.
- At about 60k context: MUST save state to the track and log, then tell the owner to `/clear`. Do not wait for 100k.
- Compact only mid-task with unsaved reasoning. If state is saved, `/clear` is cheaper.
