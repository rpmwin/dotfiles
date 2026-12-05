---
name: spec
description: Turns an agreed idea into a spec with a PR-sized task list. Use before building anything bigger than one small change.
---

# Spec

## Rules

- File: `docs/specs/<slug>.md` (no repo: `~/dev/notebook/specs/`). MUST link the idea, brainstorm and ADRs it comes from.
- MUST split the work into tasks of one PR each, ordered so each merges on its own.
- Each task runs as one chat = one worktree = one PR: "implement task N of docs/specs/<slug>.md".
- When a task's PR merges, MUST tick it and add the PR link. Set `Status: done` when all are ticked.
- MUST commit it: `docs(spec): <slug>`.

## Output

```markdown
# <feature>

Status: draft | ready | in progress | done
Sources: <idea / brainstorm / ADR links>

## Goal
## Scope
## Out of scope
## Design
## Acceptance criteria
## Tasks
- [ ] 1. <one PR-sized task>
```
