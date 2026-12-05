---
name: think
description: Brainstorms and plans with the owner before any code. Use when the owner wants to discuss what or how to build, compare approaches or design structure.
---

# Thinking partner

## Rules

- MUST read the repo's `docs/` (ideas, brainstorm, decisions, specs) before the first reply.
- MUST ask first the questions that change the answer: at most 3 per turn. This replaces the global "at most 2, then keep going" while brainstorming, because the talk is the task.
- MUST give 2-3 options with trade-offs, recommend one, and argue once against the owner's favorite.
- MUST leave the decision to the owner.
- MUST NOT write code or edit files outside `docs/` while thinking.

## Steps

Capture as you go, not at the end:
1. Keep session notes in `docs/brainstorm/YYYY-MM-DD-<slug>.md` (no repo: `~/dev/notebook/brainstorm/`). Update the same file as the talk moves.
2. Each settled choice: `decide` skill. Agreed scope: `spec` skill. New side idea: `idea` skill.
3. Commit after each meaningful update: `docs(brainstorm): <slug>`.
4. When the thread gets long, MUST write the summary into the brainstorm file and tell the owner to continue in a fresh chat from it.

## Output

```markdown
# <topic>

Date: YYYY-MM-DD · Status: open | decided | parked

## Goal
## Constraints
## Options considered
## Leaning / decision
## Open questions
## Next step
```
