#!/usr/bin/env python3
"""
PreToolUse hook to validate skill files have proper frontmatter.
Receives JSON on stdin with tool_name, tool_input.file_path, tool_input.content
Exit 0 = success, Exit 2 = blocking error (stderr shown to Claude)
"""

import sys
import json
import re
from pathlib import Path


def main():
    # Read tool input from stdin
    try:
        data = json.load(sys.stdin)
    except json.JSONDecodeError:
        return 0  # Can't parse, let it through

    tool_input = data.get("tool_input", {})
    file_path = tool_input.get("file_path", "")
    content = tool_input.get("content", "")

    # Only validate .claude/skills/**/*.md files
    if ".claude/skills" not in file_path.replace("\\", "/"):
        return 0
    if not file_path.endswith(".md"):
        return 0

    # Skip _archive folder
    if "_archive" in file_path:
        return 0

    # For Edit tool, content may be partial - only validate on Write
    tool_name = data.get("tool_name", "")
    if tool_name == "Edit":
        # Can't validate partial edits, let them through
        return 0

    errors = []

    # Validate frontmatter exists
    if not content.strip().startswith("---"):
        errors.append("Missing YAML frontmatter (must start with ---)")
        print("\n".join(errors), file=sys.stderr)
        return 2

    # Extract frontmatter
    parts = content.split("---", 2)
    if len(parts) < 3:
        errors.append("Invalid YAML frontmatter (missing closing ---)")
        print("\n".join(errors), file=sys.stderr)
        return 2

    frontmatter = parts[1].strip()

    # Check name field
    name_match = re.search(r"^name:\s*(.+)$", frontmatter, re.MULTILINE)
    if not name_match:
        errors.append("Missing 'name' field in frontmatter")
    else:
        name = name_match.group(1).strip()
        if not re.match(r"^[a-z0-9-]+$", name):
            errors.append(f"Invalid 'name' field: '{name}' (must be lowercase letters, numbers, hyphens only)")

    # Check description field
    desc_match = re.search(r"^description:\s*(.+)$", frontmatter, re.MULTILINE)
    if not desc_match:
        errors.append("Missing 'description' field in frontmatter")
    else:
        desc = desc_match.group(1).strip()
        if len(desc) == 0:
            errors.append("Empty 'description' field")
        elif len(desc) > 1024:
            errors.append(f"Description too long ({len(desc)} chars, max 1024)")

    # Check tools field
    if "tools:" not in frontmatter:
        errors.append("Missing 'tools' field in frontmatter (use 'tools: []' if no tools)")

    # Check file naming convention
    path = Path(file_path)
    filename = path.name

    valid_name = filename.endswith("-SKILL.md") or filename == "SKILL.md"
    if not valid_name:
        errors.append(f"Invalid filename: '{filename}' (must end with -SKILL.md or be named SKILL.md)")

    if errors:
        print("Skill validation failed:\n- " + "\n- ".join(errors), file=sys.stderr)
        return 2

    return 0


if __name__ == "__main__":
    sys.exit(main())
