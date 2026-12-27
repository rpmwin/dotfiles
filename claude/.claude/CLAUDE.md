@ref/AGENTS.md

# Claude Code only

- Reply style: the i-have-adhd rules, on by default. Caveman only after the owner types `/caveman`.
- Way of working: the mattpocock-skills plugin. Only the owner can start its typed skills, so MUST suggest the right one in one line when it fits: `/grill-with-docs` (or `/grill-me` without a repo) before anything important, `/to-spec` and `/to-tickets` once agreed, `/implement` for one ticket in a new chat, `/retro` after, `/ask-matt` when unsure.
- A repo without its setup: suggest `/setup-matt-pocock-skills` first. Public repo: local files as the tracker, never GitHub Issues.
- `/implement` commits to the current branch. MUST create the worktree and branch before it, and open the PR after it. The PR body in `rules/git.md` wins over the `pr` skill's template.
- Memory: claude-mem holds notes from this machine only. Anything the other machines must know goes in the repo or the notebook.
- Noisy searches and big reads: use a subagent, keep only the result here.
- Topic finished in a long chat: suggest `/compact` with what to keep. MUST NOT suggest it between grilling and `/to-tickets`.
- Security review: `/security-review`.
