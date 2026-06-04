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
    ↓ /engine:verify <slug>  (new dedicated skill)
Skill SKILL.md archived to .engine/archive/
Code takes over
```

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
