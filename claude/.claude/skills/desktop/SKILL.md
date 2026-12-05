---
name: desktop
description: Token-lean desktop and device work. Use before computer use, iOS Simulator or Android Emulator tasks that involve screenshots or UI input.
---

# Desktop and device screenshots

Each full screenshot costs about 1-2k tokens and stays in context for the rest of the session.

## Rules

- MUST try a text source first: the app's CLI, logs, an accessibility or UI dump (`agent-device snapshot`), or files on disk.
- MUST screenshot only to locate a target or check an outcome, not after every action.
- SHOULD zoom or crop to the region of interest instead of a full-screen capture.
- SHOULD chain several inputs (type, key, tap) before the next screenshot when their effect is predictable.
- MUST NOT screenshot an unchanged screen again to "check again". Wait for a real change first.
