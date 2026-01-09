#!/usr/bin/env python3
"""
PostToolUse hook to automatically sync files between tiers.

Fires after Write/Edit operations. Handles TWO sync systems:

1. Spec-Sync (3-tier):
   - Specs/ → syncs to production/ and .claude/skills/
   - production/ → syncs to Specs/ and .claude/skills/
   - .claude/skills/ → syncs to Specs/ and production/

2. GTME-Skills Sync (2-tier bidirectional):
   - production/GTME-skills/skills/* ↔ .claude/skills/*

Receives JSON on stdin with tool_name, tool_input, tool_result.
Exit 0 = success (always, sync is non-blocking)
"""

import sys
import json
import os
from pathlib import Path


def main():
    # Read tool input from stdin
    try:
        data = json.load(sys.stdin)
    except json.JSONDecodeError:
        return 0  # Can't parse, skip silently

    tool_input = data.get("tool_input", {})
    file_path = tool_input.get("file_path", "")

    if not file_path:
        return 0

    # Normalize path
    file_path = Path(file_path).resolve()
    project_dir = Path(os.environ.get("CLAUDE_PROJECT_DIR", ".")).resolve()

    # Quick check: is file in a sync-relevant location?
    path_str = str(file_path).replace("\\", "/").lower()

    in_specs = "/specs/" in path_str
    in_production = "/production/" in path_str
    in_skills = "/.claude/skills/" in path_str
    in_gtme_skills = "/production/gtme-skills/" in path_str

    if not (in_specs or in_production or in_skills):
        return 0  # Not in sync-relevant location

    # Skip files that shouldn't trigger sync
    skip_patterns = [
        "sync.yaml",
        "gtme-sync.yaml",
        "CHANGELOG.md",
        ".git/",
        "__pycache__",
        ".pyc",
        ".gitkeep",
    ]

    if any(pattern in path_str for pattern in skip_patterns):
        return 0

    # GTME-Skills Sync (bidirectional between GTME-skills and .claude/skills)
    if in_gtme_skills or in_skills:
        try:
            sys.path.insert(0, str(project_dir / "production" / "GTME-skills" / "scripts"))
            from gtme_sync import GTMESyncEngine

            engine = GTMESyncEngine()
            result = engine.sync_file(str(file_path))

            if "Synced:" in result:
                print(result)
            # Skip silently if already synced or excluded

        except ImportError:
            # GTME sync engine not yet installed, skip silently
            pass
        except Exception as e:
            print(f"[GTME-SYNC ERROR] {e}", file=sys.stderr)

    # Spec-Sync (3-tier between Specs/, production/, .claude/skills/)
    # Only run if in specs or production (but NOT in GTME-skills)
    if (in_specs or (in_production and not in_gtme_skills)):
        try:
            sys.path.insert(0, str(project_dir / ".claude" / "skills" / "spec-sync" / "scripts"))
            from sync_engine import SyncEngine

            engine = SyncEngine(project_dir)
            result = engine.sync_single_file(file_path)

            if result.get("synced"):
                ops = result.get("operations", [])
                if ops:
                    print(f"[SYNC] {result['file']}: {', '.join(ops)}")
            elif result.get("conflict"):
                print(f"[CONFLICT] {result['message']}", file=sys.stderr)
                print("  Resolve with: python .claude/skills/spec-sync/scripts/sync_engine.py --spec PROJECT --resolve SOURCE", file=sys.stderr)

        except ImportError:
            pass
        except Exception as e:
            print(f"[SYNC ERROR] {e}", file=sys.stderr)

    return 0  # Always return success (non-blocking)


if __name__ == "__main__":
    sys.exit(main())
