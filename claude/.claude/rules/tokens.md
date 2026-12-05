# Token economy

Every line in context is sent again on every turn, so waste adds up.

- MUST read only what the task needs: Grep or Glob first, then Read with `offset` and `limit` on big files.
- MUST NOT re-read a file already in context or just edited.
- MUST cap command output (`| head`, `-q`, `--oneline`, `jq`). MUST NOT dump logs, lockfiles, transcripts or generated files.
- SHOULD prefer text and JSON over screenshots.
- MUST run independent tool calls in one turn, and load all expected deferred tools in one ToolSearch call.
- MUST use a subagent only for a broad, noisy search, never for a known file or symbol. SHOULD give simple subagent work a cheaper model.
- MUST reply with the answer only: no recap of tool output, no restating the question.
- Code in chat: MUST show only changed lines plus 1-2 lines of context.
- MUST check `MEMORY.md` before saving a memory. A rule that belongs in a `CLAUDE.md` MUST go there, not in memory.
- SHOULD tell the owner to `/clear` when the topic changes, or to `/compact` (saying what to keep) when context is large mid-task.
- Browser: MUST search in standard mode first.
- Browser: MUST read pages with `get_page_text`.
- Browser: SHOULD take screenshots last, at `scale: 0.5`.
- Browser: MUST load the `browser` skill before web page work.
