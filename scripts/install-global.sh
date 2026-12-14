#!/usr/bin/env bash
# Install this workspace template globally into ~/.claude so the orchestrator,
# skills, rules, hooks and MCP CLI work in EVERY project.
#
# Idempotent. Never deletes: anything it would overwrite is first copied to
# ~/.claude/backups/workspace-install-<timestamp>/ (see CLAUDE.md archive policy).
#
# Usage: bash scripts/install-global.sh
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="${CLAUDE_HOME:-$HOME/.claude}"
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP="$DEST/backups/workspace-install-$TS"

mkdir -p "$DEST" "$BACKUP"

backup() { # backup <path-in-DEST>
  local p="$1"
  [ -e "$p" ] || return 0
  mkdir -p "$BACKUP/$(dirname "${p#"$DEST"/}")"
  cp -a "$p" "$BACKUP/${p#"$DEST"/}"
}

# Copy a directory's contents into a destination, backing up files that differ.
sync_dir() { # sync_dir <src> <dst>
  local src="$1" dst="$2" f rel
  mkdir -p "$dst"
  while IFS= read -r -d '' f; do
    rel="${f#"$src"/}"
    if [ -e "$dst/$rel" ] && ! cmp -s "$f" "$dst/$rel"; then backup "$dst/$rel"; fi
    mkdir -p "$(dirname "$dst/$rel")"
    cp -a "$f" "$dst/$rel"
  done < <(find "$src" -type f -not -path '*/node_modules/*' -not -path '*/__pycache__/*' -print0)
}

echo "==> Skills"
for d in "$REPO"/.claude/skills/*/; do
  sync_dir "${d%/}" "$DEST/skills/$(basename "$d")"
done
for d in "$REPO"/.claude/plugins/braintrust-tracing/skills/*/; do
  [ -d "$d" ] && sync_dir "${d%/}" "$DEST/skills/$(basename "$d")"
done

echo "==> Rules"
sync_dir "$REPO/.claude/rules" "$DEST/rules"

echo "==> Hooks"
sync_dir "$REPO/.claude/hooks" "$DEST/hooks"
# Hook wrappers cd into the project's hooks dir; point them at the global copy.
for f in "$DEST"/hooks/*.sh; do
  sed -i 's#\$CLAUDE_PROJECT_DIR/\.claude/hooks#$HOME/.claude/hooks#g' "$f"
done
# Prebuilt dist/*.mjs has no runtime deps; chmod for convenience.
chmod +x "$DEST"/hooks/*.sh

echo "==> Braintrust tracing plugin (no-op unless TRACE_TO_BRAINTRUST=true)"
sync_dir "$REPO/.claude/plugins/braintrust-tracing/hooks" "$DEST/workspace-plugins/braintrust-tracing/hooks"
chmod +x "$DEST"/workspace-plugins/braintrust-tracing/hooks/*.sh

echo "==> settings.json (merge hooks, keep everything else)"
backup "$DEST/settings.json"
python3 - "$REPO/.claude/settings.json" "$DEST/settings.json" <<'PY'
import json, os, sys
src, dst = sys.argv[1], sys.argv[2]
new = json.load(open(src))
cur = json.load(open(dst)) if os.path.exists(dst) else {}

def fix(cmd: str) -> str:
    return (cmd
        .replace("$CLAUDE_PROJECT_DIR/.claude/plugins/braintrust-tracing", "$HOME/.claude/workspace-plugins/braintrust-tracing")
        .replace("$CLAUDE_PROJECT_DIR/.claude/hooks", "$HOME/.claude/hooks"))

hooks = cur.setdefault("hooks", {})
for event, groups in new.get("hooks", {}).items():
    existing = hooks.setdefault(event, [])
    seen = {h.get("command") for g in existing for h in g.get("hooks", [])}
    for g in groups:
        g2 = json.loads(json.dumps(g))
        for h in g2["hooks"]:
            h["command"] = fix(h["command"])
        g2["hooks"] = [h for h in g2["hooks"] if h["command"] not in seen]
        if g2["hooks"]:
            existing.append(g2)
json.dump(cur, open(dst, "w"), indent=2, ensure_ascii=False)
open(dst, "a").write("\n")
PY

echo "==> Global CLAUDE.md (managed block)"
backup "$DEST/CLAUDE.md"
python3 - "$DEST/CLAUDE.md" <<'PY'
import os, sys
path = sys.argv[1]
start, end = "<!-- workspace-template:start -->", "<!-- workspace-template:end -->"
block = f"""{start}
## MANDATORY: Load Orchestrator First

Before any complex task, read `~/.claude/skills/orchestrator/SKILL.md`.
It defines the orchestrator/worker roles. Load the matching domain guide from
`~/.claude/skills/orchestrator/references/domains/` before decomposing:

| Task Type | Domain Guide |
|-----------|--------------|
| Feature, bug, refactor | `software-development.md` |
| PR review, security | `code-review.md` |
| Codebase exploration | `research.md` |
| Test generation | `testing.md` |
| Docs, READMEs | `documentation.md` |
| CI/CD, deployment | `devops.md` |
| Data analysis | `data-analysis.md` |
| Project planning | `project-management.md` |

Operational rules live in `~/.claude/rules/` (agent orchestration, continuity,
observe-before-editing, explicit identity). Continuity skills: `continuity_ledger`,
`create_handoff`, `resume_handoff`. Archive policy: never delete, move to `_archive/`.
{end}
"""
text = open(path).read() if os.path.exists(path) else ""
if start in text and end in text:
    a, b = text.index(start), text.index(end) + len(end)
    text = text[:a] + block.rstrip("\n") + text[b:]
else:
    text = (text.rstrip("\n") + "\n\n" if text.strip() else "") + block
open(path, "w").write(text)
PY

echo "==> Python CLI (mcp-exec, mcp-generate, mcp-discover)"
if command -v uv >/dev/null; then
  uv tool install --editable "$REPO" --with "mcp<2" --force
else
  echo "   uv not found - install uv, then: uv tool install --editable \"$REPO\" --with 'mcp<2'"
fi

echo
echo "Done. Backups (if any): $BACKUP"
rmdir "$BACKUP" 2>/dev/null || true
