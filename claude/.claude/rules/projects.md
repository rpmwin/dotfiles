---
paths:
  - "~/dev/**"
---

# Personal Projects Context

Exploratory work — stacks vary per project. Projects live in `~/dev/pro` (serious) and `~/dev/fun` (play).

## Directives

- MUST check existing files to determine stack before assuming language/framework.
- MUST suggest alternatives if a better approach exists — exploratory mode OK.
- MUST NOT apply production-level strictness here unless asked.
- Homelab / k8s work is a learning environment — suggestions welcome.

## Layout

| Path | What |
|---|---|
| `~/dev/pro/<repo>` | serious projects |
| `~/dev/fun/<repo>` | experiments and games |
| `~/dev/notebook` | notes not tied to a repo, and the index of all repos |
| `~/dotfiles` | machine and Claude config |

A new repo is private by default and starts with `README.md` (what, how to run), `CLAUDE.md` (from `~/dotfiles/docs/templates/project-CLAUDE.md`) and `.gitignore`. Add `docs/` folders only when there is something to put in them.

## Thinking before code

- Ideas, brainstorms, decisions and specs live as separate files in the repo's `docs/` (`ideas/`, `brainstorm/`, `decisions/`, `specs/`); not tied to a repo → `~/dev/notebook`.
- MUST capture them continuously with the `idea`, `think`, `decide`, `spec` skills, not as a final step.
- MUST read `docs/specs/` and `docs/decisions/` before planning or building in a repo.
- Build work follows the spec: one task = one thread = one worktree = one PR.
