# Git

Lanes, by the repo's `origin`:
- `github.com/rpmwin/*`: branch, push, open a PR and give the link. Pre-approved.
- `rpmwin/notebook` only (notes): MAY also commit straight to `main` and push it. No other repo gets this.
- Any other remote, or none: commit locally. MUST NOT push, open a PR or tag unless asked in the current chat. One approval covers one push.

All repos:
- MUST run `git fetch` and branch off the latest `origin/main`, one concern per branch and PR.
- MUST NOT commit to the default branch (notebook excepted).
- MUST NOT push to the default branch (notebook excepted), force-push or tag unless asked in the current chat.
- Merging, `github.com/rpmwin/*` only: MAY squash-merge a PR Claude opened once CI passes (or the repo has none), Claude has read the whole diff, and the PR holds only its own change. Then MUST give the owner the PR link and merge commit.
- MUST ask before merging a PR that changes Claude's rules, permissions, hooks or settings, touches secrets, or deletes data, unless the owner asked for that merge in the current chat. Other remotes: merge only when asked in the current chat.
- MUST NOT switch branches in a checkout another task uses. Add a worktree.
- MUST run `git status` first. MUST stage named paths only, never `git add -A`, `--all` or `.`, and never the owner's unrelated changes.
- MUST commit after each working step without asking: small, one concern. Not passing yet: start the subject with `wip:`.
- MUST review `git diff --cached` before each commit. MUST NOT commit secrets, `.env`, keys or tokens.
- MUST NOT use `--no-verify`. Fix what the hook reports.
- MUST NOT amend, rebase or reset pushed commits. To update a pushed branch, merge `origin/main` into it.
- MUST ask before discarding uncommitted work: `git reset --hard`, `git clean`, `git checkout -- .`, `git restore .`, `git stash drop`, deleting a branch.

Commit subject: `type(scope): summary`, type one of feat, fix, refactor, docs, chore, test, perf, build, ci. Imperative, lowercase, no period, under 60 characters. Body only when the why is not obvious: 1-3 lines, wrapped at 72, no file list.

PRs: SHOULD be reviewable in 10 minutes. Title: the commit subject. The owner reviews and squash-merges, or Claude merges under the merging rule above. MUST use this body, dropping only empty sections:

```markdown
## What
- <one change per line>

## Why
<1-2 sentences: the problem or goal>

## How to test
- <command or step> → <expected result>

## Notes
- <risks, follow-ups, what was not verified>
```
