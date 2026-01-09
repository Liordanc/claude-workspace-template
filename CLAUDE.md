# CLAUDE.md - Workspace Template

---

## MANDATORY: Load Orchestrator First

**Before any complex task, load the orchestrator skill:**

```
Read: .claude/skills/orchestrator/SKILL.md
```

The orchestrator defines how you operate:
- **Orchestrator role**: Decompose tasks, spawn worker agents, synthesize results
- **Worker role**: Execute specific tasks directly when spawned by orchestrator
- **Domain guides**: Load relevant domain guide before decomposing

**Domain Guides** (in `.claude/skills/orchestrator/references/domains/`):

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

---

## System Architecture

This workspace implements a **three-layer system**:

### Layer 1: Skills (`.claude/skills/`)

**What:** Standard Operating Procedures (SOPs) in markdown with YAML frontmatter
**Purpose:** Define "how to do things" - workflows, decision trees, checklists
**Structure:**
- Simple skills: `.claude/skills/[skill-name]-SKILL.md`
- Complex skills: `.claude/skills/[skill-folder]/SKILL.md` with nested `references/` and `scripts/`

### Layer 2: Orchestration (Claude)

**What:** Decision-making layer (you!)
**Purpose:** Read skills, make decisions, call tools based on context
**Before any task:** Check relevant skills via YAML frontmatter to determine if invocation conditions match

### Layer 3: Executions

**What:** Deterministic execution layer
**Components:**
- `scripts/` - Reusable Python CLI workflows
- `servers/` - Generated MCP wrappers (via `uv run mcp-generate`)

---

## Project Structure

```
workspace/
├── .claude/                    # Plugin system
│   ├── skills/                 # SOPs with YAML frontmatter
│   ├── rules/                  # Operational guardrails
│   ├── hooks/                  # Event-driven automation
│   ├── plugins/                # Optional plugins (tracing, etc.)
│   └── settings.json           # Hook configuration
│
├── thoughts/                   # Context persistence
│   ├── ledgers/                # Session state (survives /clear)
│   └── shared/
│       ├── handoffs/           # Cross-session docs
│       └── plans/              # Implementation designs
│
├── src/                        # MCP runtime
│   └── runtime/                # Client, harness, generators
│
├── scripts/                    # Reusable CLI workflows
├── servers/                    # Generated MCP wrappers (gitignored)
├── samples/                    # Schema examples for testing
├── references/                 # Domain knowledge docs
│
├── CLAUDE.md                   # This file
├── CLAUDE.local.md             # Local config (gitignored)
├── .env                        # Environment variables (gitignored)
├── mcp_config.json             # MCP server config
└── pyproject.toml              # Python dependencies
```

---

## Output Formatting

### Clickable File Links - MANDATORY

**ALWAYS provide clickable markdown links when creating or referencing files.**

```markdown
# Good - Complete response with clickable link
I've created the script for you.

**[process_data.py](scripts/process_data.py)**

# Bad - No link provided
I've created the file in the scripts folder.
```

### Rules

1. **After creating a file:** Immediately provide clickable markdown link
2. **When referencing files:** Always use markdown links, not raw paths
3. **Format:** `[filename.ext](relative/path/from/workspace/root/filename.ext)`

---

## Operating Principles

### 1. Check Tools First

**If a tool exists for the task, use it.** Don't re-implement logic.

**Tool hierarchy:**
1. Python script in `scripts/`
2. MCP server (run `uv run mcp-generate` to create wrappers)
3. Manual execution (only if no tool exists)

### 2. Self-Anneal on Errors

**When errors occur:**
1. Fix the tool (Python script, MCP call)
2. Update the skill (SOP) with new learnings
3. System gets stronger over time

### 3. Local files are for processing

Final deliverables should go to appropriate destinations:
- Reports → git commit
- Published content → relevant platform
- Temporary files → `tmp/` (deletable)

---

## Context Persistence (Continuity System)

**State that survives `/clear` operations.**

Your context window will be automatically compacted as it approaches its limit. The Continuity System preserves state across these boundaries:

- **Do NOT stop tasks early** due to token budget concerns
- **Update ledger before context fills** (~70%) - then use `/clear`
- **Be as persistent and autonomous as possible** - complete tasks fully

### Ledgers (`thoughts/ledgers/`)

Session state files that reload automatically after `/clear`:

**Ledger workflow:**
1. Update ledger before context fills (~70%)
2. Mark uncertain items as `UNCONFIRMED:`
3. Use `/clear` (not auto-compact)
4. Ledger auto-loads via SessionStart hook

**Why clear > compact:** Each compaction creates "summary of summary" - signal degrades. Ledgers preserve full fidelity.

### Handoffs (`thoughts/shared/handoffs/`)

Cross-session documentation for multi-day work:
- Created manually (`/create_handoff`) or automatically (PreCompact hook)
- Git-tracked for permanent record

**Skills:**

| Skill | When to Use |
|-------|-------------|
| `continuity_ledger` | Create/update ledgers before `/clear` |
| `create_handoff` | Generate handoff at session end |
| `resume_handoff` | Resume from previous handoff |

---

## MCP Runtime

### Commands

```bash
# Generate Python wrappers from mcp_config.json
uv run mcp-generate

# Run a script with MCP harness
uv run python -m runtime.harness scripts/your_script.py --args

# Discover schemas from API responses
uv run mcp-discover
```

### Workflow

1. Configure servers in `mcp_config.json`
2. Run `uv run mcp-generate` to create wrappers in `servers/`
3. Import in scripts: `from servers.your_server import your_tool`
4. Execute with harness: `uv run python -m runtime.harness scripts/your_script.py`

---

## End-of-Work Reflection

After completing significant work, check:

1. **Knowledge Gap** - Did I lack context that would have helped? → Propose adding to `references/`
2. **Process Improvement** - Was the process inefficient? → Propose updating skill
3. **Tool Opportunity** - Did I do manual work that should be automated? → Propose creating a script

Always ask user approval before adding/updating files.

---

## Archive Policy

- NEVER use `rm`, `del`, or delete commands
- If deletion requested: Move to `_archive/[YYYY-MM-DD]_[filename]`
- Always backup before significant changes

---

## Customizing This Template

### Adding Domain-Specific Skills

1. Create skill file: `.claude/skills/[skill-name]-SKILL.md` or `.claude/skills/[skill-folder]/SKILL.md`
2. Add YAML frontmatter with triggers
3. Reference in CLAUDE.md if frequently used

### Adding MCP Servers

1. Add server config to `mcp_config.json`
2. Add API keys to `.env`
3. Run `uv run mcp-generate`
4. Document in `references/mcps/`

### Adding Reference Docs

1. Create markdown in `references/`
2. Link from CLAUDE.md or relevant skills

---

## Python Environment

```bash
# Create virtual environment
uv venv

# Install dependencies
uv pip install -e .

# Install with dev tools
uv pip install -e ".[dev]"

# Install with tracing
uv pip install -e ".[tracing]"
```
