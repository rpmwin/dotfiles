---
paths:
  - "**/*.py"
  - "**/pyproject.toml"
---

# Python

- Project with a `pyproject.toml`, or a script with a `# /// script` header: MUST use `uv` (`uv run`, `uv add`, `uv sync`). MUST NOT use bare `pip`.
- Stdlib-only script with no `pyproject.toml`: MAY run it with `python3` when its README or `CLAUDE.md` says so. MUST NOT add packaging just to run it.
- MUST run `ruff check` and `ruff format --check` on the files you changed, and `pyright` when the project configures it.
- MUST NOT fix lint in code you did not touch.
- Tests: MUST run `uv run pytest -q <path>` for the affected path first, and the full suite before a PR.
