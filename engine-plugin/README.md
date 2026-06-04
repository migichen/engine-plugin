# Engine Plugin

**Turn a `DESIGN.md` into a working Claude Code agent system.**

The engine reads your design document and generates Claude Code skills, monitors, and hooks that realize the design using LLM orchestration. Skills are pure LLM instructions — no code in their bodies. When a skill is called frequently enough, it prompts you to migrate it to real code (hooks are shell scripts, as required by the Claude Code hook system).

---

## Quick start

```bash
# 1. Install the plugin
claude --plugin-dir ./engine-plugin

# 2. Write your design
cat > DESIGN.md << 'EOF'
# My Agent System

## Daily report
Every morning, compile outstanding GitHub issues and email a summary to the team.

## Slack notifier
When a build fails, post the error summary to #eng-alerts on Slack.

## Code reviewer
On every PR, check for missing tests and leave a comment.
EOF

# 3. Run the engine
/engine

# 4. Fix anything
/engine fix the daily-report skill should CC the manager

# 5. Watch usage
/engine:status
```

---

## Commands

| Command | What it does |
|---|---|
| `/engine` | Read `DESIGN.md`, generate skills/monitors/hooks |
| `/engine <path>` | Use a specific design file |
| `/engine <fix instruction>` | Fix a generated artifact |
| `/engine:status` | Show all artifacts and usage counts |
| `/engine:migrate <slug>` | Propose migration of a hot skill to code |
| `/engine:verify <slug>` | Confirm migration worked and retire the skill |
| `/engine:usage-tracker` | Explain the usage tracking system |

---

## How it works

```
DESIGN.md
    ↓ /engine
Decompose into goals
    ↓
Ambiguity check → ask user if needed
    ↓
Generate artifacts
  ├── .claude/skills/<slug>/SKILL.md     (LLM-driven commands)
  ├── .claude/monitors/monitors.json     (background watchers)
  └── .claude/hooks/hooks.json           (tool interceptors)
    ↓
Write .engine/registry.json (tracks usage)
    ↓
PostToolUse hook increments usage_count per skill call
    ↓
At 10 calls → migration notice
    ↓ /engine:migrate <slug>
Coding agent writes real implementation
    ↓ /engine:verify <slug>
SKILL.md copied to .claude/tools/<slug>/SKILL.md
Original SKILL.md kept at .claude/skills/<slug>/SKILL.md
Code takes over — skill stays live for revert
    ↓ (if requirements change)
/engine revert <slug> → status back to llm, code left in place
```

---

## Features

**Ambiguity batching.** Before generating anything, the engine collects every unclear goal, missing tool, circular dependency, and underspecified trigger into a single list — then asks you to resolve them all in one reply. It never generates partial artifacts while ambiguity remains.

**MCP and tool availability check.** During decomposition the engine reads `.mcp.json` and `settings.json` to verify that every required MCP server or tool is actually configured. If a goal needs GitHub MCP and it isn't wired up, the engine flags it as ambiguous before writing any files.

**Circular dependency detection.** When goals depend on each other, the engine checks for cycles across the full plan and reports them before generating artifacts.

**Per-artifact migration threshold.** Each entry in `.engine/registry.json` carries its own `threshold` value. Set it high for rarely-used utilities, low for hot paths, or `9999` to permanently silence migration prompts for a specific skill.

**"Later" memory.** If you decline a migration with "later", the engine sets `status: "proposed"` in the registry. The skill stays active and will be flagged again automatically the next time its usage count increments past the threshold — you won't be asked on every single call.

**Splitting enforcement.** The engine refuses to create a skill that handles more than one unrelated action. If a design goal covers two distinct triggers or outputs, the engine splits it into two skills automatically and confirms the names with you.

**Sub-agent delegation for large skills.** Skills with more than 5 logical steps are not allowed to grow unchecked. The engine extracts steps 4+ into a helper skill and wires the parent to call it, keeping each skill focused and readable.

**Migration brief.** Before a coding agent is launched, the engine writes a structured brief at `.engine/migration-<slug>.md` covering the goal, all steps, expected input/output, MCP dependencies, and a verification checklist. The coding agent works from this brief, not from the conversation.

**Skill preserved alongside code.** When `/engine:verify` finalizes a migration, the original `SKILL.md` is copied to `.claude/tools/<slug>/SKILL.md` and the active copy at `.claude/skills/<slug>/SKILL.md` is left untouched — never deleted. If a design requirement changes and the code implementation no longer fits, run `/engine:revert <slug>` (via `/engine revert <slug>`) to switch the artifact back to LLM mode instantly, without losing the code.

**Named fix patterns.** `/engine <fix>` recognizes nine distinct fix types: correction, trigger narrowing, skill split, skill merge, schedule change, hook scope restriction, skill delete (with confirmation), add-new-skill mid-session, and revert-to-skill. Each pattern has specific rules around what to preserve (usage counts, frontmatter) and what to reset.

**DESIGN.md stays in sync.** Every fix is written back to `DESIGN.md` so it remains the authoritative source of truth. The engine updates the relevant goal section in plain language — no internal jargon leaks into the design file.

**Git tracks the whole workspace.** On initial generation the engine commits `DESIGN.md` + all artifacts as a baseline. Every subsequent `/engine <fix>`, migration, and revert is committed automatically, giving a full history of how the design and its artifacts evolved together.

---

## Design principles

**Skills are small.** Each skill serves exactly one goal. If a skill answers more than one question, the engine splits it.

**No code in skills.** Skills are pure LLM instructions in imperative Markdown. They rely on available MCP tools and Claude's capabilities — no bash scripts embedded in skill bodies.

**Usage-driven migration.** Skills that are called frequently enough become real code — faster, cheaper, and more reliable. The threshold is user-configurable (default: 10).

**Ambiguity-first.** The engine never guesses. If a design goal is unclear or requires a tool that isn't configured, it asks before generating.

---

## Plugin structure

```
engine-plugin/
├── .claude-plugin/
│   └── plugin.json
├── skills/
│   ├── engine-run/          # /engine — main generation skill
│   ├── engine-fix/          # /engine <fix> — targeted corrections
│   ├── engine-status/       # /engine:status — usage dashboard
│   ├── engine-migrate/      # /engine:migrate — propose code migration
│   ├── engine-verify/       # /engine:verify — confirm and retire migrated skill
│   └── engine-usage-tracker/ # explains usage tracking
├── hooks/
│   ├── hooks.json           # PostToolUse hook registration
│   └── track-engine-usage.sh # increments usage_count
└── README.md
```

---

## Output layout (in your project)

```
.claude/
├── skills/
│   └── <slug>/SKILL.md
├── monitors/
│   └── monitors.json
└── hooks/
    ├── hooks.json
    └── <slug>.sh
.engine/
├── plan.json
├── registry.json
└── archive/           (retired skills after migration)
```
