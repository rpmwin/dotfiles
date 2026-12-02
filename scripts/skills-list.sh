#!/bin/bash
# List every Claude skill on this machine: global, per project, archived.
# Usage: scripts/skills-list.sh [dir...]   default: ~/.claude/skills and $PROJECTS (~/dev)

roots=("$@")
[[ ${#roots[@]} -eq 0 ]] && roots=("$HOME/.claude/skills" "${PROJECTS:-$HOME/dev}")

seen=""
printf '%-9s %-18s %-62s %s\n' LAYER NAME WHERE DESCRIPTION

find -L "${roots[@]}" -name SKILL.md -not -path '*/node_modules/*' -not -path '*/.git/*' 2>/dev/null | sort | while read -r f; do
  dir="$(cd "$(dirname "$f")" && pwd -P)"
  case "$seen" in *"|$dir|"*) continue ;; esac
  seen="$seen|$dir|"

  name="$(awk -F': ' '/^name:/ {print $2; exit}' "$f")"
  desc="$(awk '/^description:/ {sub(/^description: */, ""); print; exit}' "$f" | cut -c1-70)"

  case "$f" in
    "$HOME"/.claude/skills/*) layer=global ;;
    *archive*|*-history/*)    layer=archived ;;
    *)                        layer=project ;;
  esac

  where="${f/#$HOME/~}"
  where="${where%/SKILL.md}"
  printf '%-9s %-18s %-62s %s\n' "$layer" "${name:-$(basename "$dir")}" "$where" "$desc"
done
