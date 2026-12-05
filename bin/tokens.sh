#!/bin/bash
# Token use from local Claude Code transcripts: split by model and largest chats.
# Usage: tokens.sh [days]    (default 7)
set -euo pipefail

days="${1:-7}"
if [[ ! "$days" =~ ^[1-9][0-9]*$ ]]; then
  echo "Usage: tokens.sh [days]" >&2
  exit 2
fi

python3 -I - "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects" "$days" <<'PY'
import json, sys, time
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path

root, days = Path(sys.argv[1]), int(sys.argv[2])
since = time.time() - days * 86400
replies = {}
for path in root.rglob("*.jsonl"):
    if path.stat().st_mtime < since:
        continue
    with path.open(encoding="utf-8", errors="replace") as handle:
        for line in handle:
            if '"assistant"' not in line:
                continue
            try:
                row = json.loads(line)
                message = row["message"]
                usage = message["usage"]
                if row["type"] != "assistant" or message["model"] == "<synthetic>":
                    continue
                stamp = datetime.fromisoformat(row["timestamp"].replace("Z", "+00:00")).timestamp()
            except (ValueError, KeyError, TypeError):
                continue
            if stamp < since:
                continue
            context = sum(usage.get(k) or 0 for k in
                          ("input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens"))
            output = usage.get("output_tokens") or 0
            # One reply spans several lines, and resumed chats copy old lines.
            key = (message.get("id"), row.get("requestId"))
            old = replies.get(key)
            if old is None or output > old[3]:
                # Forked chats keep the old sessionId on copied lines.
                chat = None if "subagents" in path.parts else (
                    path.relative_to(root).parts[0], row.get("sessionId") or path.stem)
                replies[key] = (message["model"], chat, context, output)

if not replies:
    sys.exit(f"No replies in the last {days} days under {root}")

def short(number):
    if number >= 1e6:
        return f"{number / 1e6:.1f}M"
    return f"{number / 1e3:.0f}k" if number >= 1e3 else str(int(number))

models, chats = defaultdict(list), defaultdict(list)
for model, chat, context, output in replies.values():
    models[model].append((context, output))
    if chat:
        chats[chat].append(context)

total = sum(r[2] for r in replies.values()) or 1
today = datetime.now(timezone.utc).astimezone().date()
print(f"Last {days} days, to {today}\n")
print("By model (subagents included):")
for model, rows in sorted(models.items(), key=lambda m: -sum(r[0] for r in m[1])):
    context = sum(r[0] for r in rows)
    print(f"- {model}: {len(rows):,} replies ({100 * len(rows) / len(replies):.0f}%), "
          f"context {short(context)} ({100 * context / total:.0f}%), "
          f"average {short(context / len(rows))}, output {short(sum(r[1] for r in rows))}")
print(f"- total: {len(replies):,} replies, context {short(total)}, average {short(total / len(replies))}")
print("\nLargest chats, by average context per reply:")
largest = sorted(chats.items(), key=lambda c: -sum(c[1]) / len(c[1]))[:5]
for (project, session), sizes in largest:
    print(f"- {session[:8]} {project}: average {short(sum(sizes) / len(sizes))}, "
          f"max {short(max(sizes))}, {len(sizes)} replies, context {short(sum(sizes))}")
PY
