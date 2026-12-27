#!/usr/bin/env python3
"""Check the state files of the workspace repo.

Usage:
  state_lint.py --all [--root DIR]   every state file in the workspace repo
  state_lint.py FILE...              only these files; other files are ignored
  state_lint.py --self-test

Exit code: 0 clean, 1 errors found, 2 wrong usage.
"""
import argparse
import re
import sys
import tempfile
from datetime import datetime
from pathlib import Path

TRACK_LIMIT = 60
POINTER_LIMIT = 15
LOG_LIMIT = 10
KEYS = ("track", "project", "status", "updated", "device")
STATUSES = ("active", "paused", "done")
SECTIONS = ["Purpose", "Owns", "Status", "Next", "Inbox", "Log"]
MAP_KEYS = ("area", "repo", "path", "tracks")

DATE = r"\d{4}-\d{2}-\d{2}"
STAMP = DATE + r"T\d{2}:\d{2}(?::\d{2})?\+05:30"
LINE_RULES = {
    "Status": (rf"- ({DATE}) \S", "'- YYYY-MM-DD <fact>'"),
    "Next": (r"\d+\. (?:Owner|Claude): \S", "'N. Owner: <step>' or 'N. Claude: <step>'"),
    "Inbox": (rf"- ({STAMP}) from \S+: \S", "'- <time>+05:30 from <track>: <text>'"),
    "Log": (rf"- ({STAMP}) \S+: \S", "'- <time>+05:30 <device>: <text>'"),
}
LESSON = rf"- ({DATE}) [^\s:]+: .*Change: \S"
# /Users/Shared is a fixed macOS folder, not a user name.
HOME_PATH = re.compile(r"/Users/(?!Shared\b)[A-Za-z0-9._-]+")
SECRET = re.compile(
    r"gh[pousr]_[A-Za-z0-9]{30,}|github_pat_\w{30,}|\bsk-[A-Za-z0-9_-]{20,}"
    r"|\bAKIA[0-9A-Z]{16}\b|\bAIza[0-9A-Za-z_-]{35}|\bxox[abprs]-[0-9A-Za-z-]{10,}"
    r"|\beyJ[\w-]{10,}\.eyJ[\w-]{10,}\.[\w-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----"
    r"|(?i:\b(?:password|passwd|secret|token|api[_-]?key)\b\s*[:=]\s*['\"]?)"
    r"(?=[A-Za-z_+/-]*\d)[A-Za-z0-9_+/-]{16,}"
)


def valid_time(text):
    try:
        datetime.fromisoformat(text)
    except ValueError:
        return False
    return True


def check_text(lines):
    """Checks every state file gets."""
    errors = []
    for number, line in enumerate(lines, 1):
        if HOME_PATH.search(line):
            errors.append((number, "/Users/<name> path; use ~ or a relative path"))
        if SECRET.search(line):
            errors.append((number, "looks like a secret or token"))
    return errors


def check_line(number, line, pattern, shape):
    match = re.match(pattern, line)
    if not match:
        return [(number, f"expected {shape}")]
    if match.groups() and not valid_time(match.group(1)):
        return [(number, f"no such date or time: {match.group(1)}")]
    return []


def check_track(path, root, lines):
    errors = []
    if len(lines) > TRACK_LIMIT:
        errors.append((0, f"{len(lines)} lines; the limit is {TRACK_LIMIT}"))
    if not lines or lines[0] != "---" or "---" not in lines[1:]:
        return errors + [(1, "missing frontmatter between '---' lines")]
    end = lines.index("---", 1)
    meta = {}
    for number, line in enumerate(lines[1:end], 2):
        key, colon, value = line.partition(":")
        if colon:
            meta[key.strip()] = (number, value.split(" #")[0].strip())
    for key in KEYS:
        if key not in meta or not meta[key][1]:
            errors.append((1, f"missing frontmatter key '{key}'"))
    project = path.parent.name
    expected = {"track": f"{project}/{path.stem}", "project": project}
    for key, (number, value) in meta.items():
        if not value:
            continue
        if key in expected and value != expected[key]:
            errors.append((number, f"{key} is '{value}'; the file path says '{expected[key]}'"))
        elif key == "status" and value not in STATUSES:
            errors.append((number, f"status '{value}' is not one of {', '.join(STATUSES)}"))
        elif key == "updated" and not (re.fullmatch(STAMP, value) and valid_time(value)):
            errors.append((number, f"updated '{value}' is not YYYY-MM-DDTHH:MM+05:30"))
        elif key == "device" and not (root / "knowledge/devices" / f"{value}.md").is_file():
            errors.append((number, f"no file knowledge/devices/{value}.md"))

    found, section, log_times = [], None, []
    for number, line in enumerate(lines[end + 1:], end + 2):
        if line.startswith("## "):
            section = line[3:].strip()
            found.append(section)
        elif section in LINE_RULES and line.strip() and not line.startswith(" "):
            pattern, shape = LINE_RULES[section]
            bad = check_line(number, line, pattern, shape)
            errors += bad
            if section == "Log" and not bad:
                stamp = re.match(pattern, line).group(1)
                log_times.append((number, datetime.fromisoformat(stamp)))
    if found != SECTIONS:
        errors.append((0, f"sections must be {', '.join(SECTIONS)}; found {', '.join(found) or 'none'}"))
    if len(log_times) > LOG_LIMIT:
        errors.append((log_times[0][0], f"{len(log_times)} log lines; keep the last {LOG_LIMIT}"))
    for (_, before), (number, after) in zip(log_times, log_times[1:]):
        if after < before:
            errors.append((number, "log lines must be oldest first"))
    return errors


def check_map(root):
    path = root / "MAP.md"
    if not path.is_file():
        return {path: [(0, "missing")]}
    lines = path.read_text(encoding="utf-8").splitlines()
    errors, entries, current = check_text(lines), {}, None
    for number, line in enumerate(lines, 1):
        if line.startswith("## "):
            name = line[3:].strip()
            if name in entries:
                errors.append((number, f"project '{name}' is listed twice"))
            current = entries[name] = {"line": number}
        elif current is not None:
            match = re.match(r"- (\w+):(.*)", line)
            if match:
                current[match.group(1)] = match.group(2).strip()
    listed = set()
    for name, entry in entries.items():
        for key in MAP_KEYS:
            if not entry.get(key):
                errors.append((entry["line"], f"{name}: missing '{key}'"))
        tracks = entry.get("tracks", "")
        if tracks in ("", "none"):
            continue
        for track in (t.strip() for t in tracks.split(",")):
            file = root / "tracks" / name / f"{track}.md"
            listed.add(file)
            if not file.is_file():
                errors.append((entry["line"], f"{name}: no file tracks/{name}/{track}.md"))
    result = {path: errors}
    for file in sorted((root / "tracks").rglob("*.md")):
        if file not in listed:
            result[file] = [(0, "track file is not listed in MAP.md")]
    return result


def classify(path):
    """Return (kind, workspace root), or (None, None) for a file we do not check."""
    parts = path.parts
    candidates = []
    if len(parts) > 3 and parts[-3] == "tracks" and path.suffix == ".md":
        candidates.append(("track", path.parents[2]))
    if len(parts) > 3 and parts[-3:-1] == ("knowledge", "devices") and path.suffix == ".md":
        candidates.append(("device", path.parents[2]))
    if len(parts) > 3 and parts[-3:-1] == ("knowledge", "lessons") and path.name in ("inbox.md", "done.md"):
        candidates.append(("lesson", path.parents[2]))
    if path.name == "MAP.md":
        candidates.append(("map", path.parent))
    for kind, root in candidates:
        # Other repos may have folders with these names.
        if is_workspace(root):
            return kind, root
    if path.name == "STATE.md":
        return "pointer", None
    return None, None


def is_workspace(root):
    return (root / "docs/conventions/state-files.md").is_file()


def lint(files):
    results, map_roots = {}, set()
    for path in files:
        kind, root = classify(path)
        if kind in ("map", "track"):
            map_roots.add(root)
        # A deleted file still triggers the map check above.
        if kind in (None, "map") or not path.is_file():
            continue
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
        # Only a STATE.md that points to tracks belongs to this system.
        if kind == "pointer" and not any("notebook/tracks/" in line for line in lines):
            continue
        errors = check_text(lines)
        if kind == "track":
            errors += check_track(path, root, lines)
        elif kind == "pointer" and len(lines) > POINTER_LIMIT:
            errors.append((0, f"{len(lines)} lines; the limit is {POINTER_LIMIT}"))
        elif kind == "lesson":
            for number, line in enumerate(lines, 1):
                if line.startswith("- "):
                    errors += check_line(number, line, LESSON, "'- YYYY-MM-DD <track>: <what>. Change: <what>.'")
        results.setdefault(path, []).extend(errors)
    for root in map_roots:
        for path, errors in check_map(root).items():
            results.setdefault(path, []).extend(errors)
    return [
        f"{path}:{number}: {message}" if number else f"{path}: {message}"
        for path, errors in sorted(results.items())
        for number, message in sorted(errors)
    ]


def all_files(root):
    files = [root / "MAP.md", root / "STATE.md"]
    for pattern in ("tracks/**/*.md", "knowledge/devices/*.md", "knowledge/lessons/*.md"):
        files += root.glob(pattern)
    return files


GOOD_TRACK = """---
track: demo/main
project: demo
status: active
updated: 2026-12-05T18:40+05:30
device: m5-air
---

# demo/main

## Purpose
A sample.

## Owns
- src/

## Status
- 2026-12-05 It works.

## Next
1. Owner: look.
2. Claude: fix.

## Inbox
- 2026-12-05T18:10+05:30 from demo/other: a fact.

## Log
- 2026-12-05T18:40+05:30 m5-air: made.
"""
GOOD_MAP = """# Map

## demo
- area: personal
- repo: github.com/rpmwin/demo (private)
- path: ~/dev/pro/demo
- tracks: main

## empty
- area: apps
- repo: github.com/rpmwin/empty (private)
- path: none
- tracks: none
"""
GOOD = {
    "docs/conventions/state-files.md": "# State files\n",
    "MAP.md": GOOD_MAP,
    "tracks/demo/main.md": GOOD_TRACK,
    "knowledge/devices/m5-air.md": "# m5-air\n- `~/dev/pro/sandbox` links to `/Users/Shared/sandbox`\n",
    "knowledge/lessons/inbox.md": "# Lessons\n\n- 2026-12-05 demo/main: slow. Change: cache.\n",
    "STATE.md": "# demo state\n[main](~/dev/notebook/tracks/demo/main.md)\n",
}
LOG_LINE = "- 2026-12-05T18:40+05:30 m5-air: made.\n"
# (file, old text, new text, expected message); old None appends, new None deletes the file.
BAD = [
    ("tracks/demo/main.md", "---\ntrack", "track", "missing frontmatter"),
    ("tracks/demo/main.md", "status: active\n", "", "missing frontmatter key 'status'"),
    ("tracks/demo/main.md", "status: active", "status: busy", "is not one of"),
    ("tracks/demo/main.md", "track: demo/main", "track: demo/x", "the file path says"),
    ("tracks/demo/main.md", "18:40+05:30\ndevice", "18:40Z\ndevice", "updated '"),
    ("tracks/demo/main.md", "device: m5-air", "device: mini", "no file knowledge/devices/mini.md"),
    ("tracks/demo/main.md", "## Owns", "## Has", "sections must be"),
    ("tracks/demo/main.md", "- 2026-12-05 It", "- It", "expected '- YYYY-MM-DD"),
    ("tracks/demo/main.md", "- 2026-12-05 It", "- 2026-13-05 It", "no such date"),
    ("tracks/demo/main.md", "1. Owner:", "1.", "expected 'N. Owner"),
    ("tracks/demo/main.md", "from demo/other", "demo/other", "from <track>"),
    ("tracks/demo/main.md", None, LOG_LINE * 10, "keep the last 10"),
    ("tracks/demo/main.md", None, LOG_LINE.replace("12-05", "12-04"), "oldest first"),
    ("tracks/demo/main.md", None, "\n" * 40, "the limit is 60"),
    ("tracks/demo/main.md", "- src/", "- /Users/someone/src", "/Users/<name> path"),
    ("tracks/demo/main.md", "- src/", "- ghp_" + "a1" * 18, "looks like a secret"),
    ("knowledge/devices/m5-air.md", None, "password = " + "ab12" * 5 + "\n", "looks like a secret"),
    ("knowledge/lessons/inbox.md", None, "- slow again\n", "Change: <what>"),
    ("STATE.md", None, "x\n" * 14, "the limit is 15"),
    ("MAP.md", "- area: apps\n", "", "empty: missing 'area'"),
    ("MAP.md", "tracks: main", "tracks: main, gone", "no file tracks/demo/gone.md"),
    ("MAP.md", "tracks: main", "tracks: none", "not listed in MAP.md"),
    ("tracks/demo/main.md", "", None, "no file tracks/demo/main.md"),
]


def write(root, files):
    for name, text in files.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")


def self_test():
    failures = 0
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp).resolve()
        good = base / "good"
        write(good, GOOD)
        for message in lint(all_files(good)):
            print(f"FAIL good sample: {message}")
            failures += 1
        for index, (name, old, new, expected) in enumerate(BAD):
            root = base / str(index)
            write(root, GOOD)
            path = root / name
            if new is None:
                path.unlink()
            else:
                assert old is None or old in GOOD[name], (name, old)
                text = GOOD[name] + new if old is None else GOOD[name].replace(old, new, 1)
                path.write_text(text, encoding="utf-8")
            messages = lint([path])
            if not any(expected in m for m in messages):
                print(f"FAIL bad sample {index}: wanted '{expected}', got {messages}")
                failures += 1
        other = base / "other"
        write(other, {"STATE.md": "x\n" * 40, "MAP.md": "x\n", "tracks/a/b.md": "x\n"})
        for message in lint(all_files(other)):
            print(f"FAIL unrelated repo: {message}")
            failures += 1
    print(f"self-test: {len(BAD)} bad samples, {failures} failures")
    return 1 if failures else 0


def main():
    parser = argparse.ArgumentParser(description="Check workspace state files.")
    parser.add_argument("files", nargs="*", type=Path)
    parser.add_argument("--all", action="store_true", help="check the whole workspace repo")
    parser.add_argument("--root", type=Path, default=Path("."), help="workspace repo for --all")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        return self_test()
    if args.all:
        root = args.root.resolve()
        if not is_workspace(root):
            parser.error(f"{root} is not the workspace repo (no docs/conventions/state-files.md)")
        files = all_files(root)
    elif args.files:
        files = [f.resolve() for f in args.files]
    else:
        parser.error("give files, --all or --self-test")
    messages = lint(files)
    for message in messages:
        print(message)
    return 1 if messages else 0


if __name__ == "__main__":
    sys.exit(main())
