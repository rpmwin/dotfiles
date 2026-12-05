---
name: idea
description: Captures a new idea as its own file. Use when the owner floats an idea, feature or project thought worth keeping, even mid-task.
---

# Idea capture

## Rules

- MUST write one file per idea, never append to a shared list.
  - Tied to the current repo: `docs/ideas/YYYY-MM-DD-<slug>.md`.
  - Not tied to a repo: `~/dev/notebook/ideas/YYYY-MM-DD-<slug>.md`.
- MUST fill in only what the owner said. Gaps go under Open questions. MUST NOT invent.
- MUST commit the file on its own: `docs(ideas): <slug>`, following `rules/git.md`.
- Mid-task: MUST tell the owner in one line, then continue the task.

## Output

```markdown
# <title>

Status: raw | exploring | planned | dropped
Date: YYYY-MM-DD

## Problem
## Context
## Rough options
## Open questions
## Links
```
