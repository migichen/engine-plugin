# Artifact Rules

Rules the engine enforces when generating skills, monitors, and hooks.

## Skill Rules

### Size constraints
- SKILL.md body: 300–1500 words
- Steps: 3–7 numbered items
- If more than 7 steps are needed, extract steps 4+ into a helper skill and call it from the parent

### Content rules
- **No code blocks** — skills are LLM instructions, not scripts
- **Imperative form** — every step starts with a verb (Read, Write, Check, Ask, Create...)
- **One goal** — the `goal` field must be answerable in one sentence
- **No "if X or Y"** — conditional branching means the skill should be split
- **`$ARGUMENTS` documented** — if the skill accepts user input, describe it explicitly

### Description (trigger) rules
- Must begin: `"This skill should be used when..."`
- Must include at least 2 specific trigger phrases in quotes
- Must NOT be vague (e.g., "helps with tasks" is rejected)
- Trigger phrases must be things a real user would type

### Forbidden patterns
- A skill that creates another skill (use the engine itself for that)
- A skill that deletes skills or registry entries (irreversible — ask the user instead)
- A skill that reads credentials or API keys inline (use env vars or MCP server config)

## Monitor Rules

### When to use a monitor vs. a skill
| Situation | Use |
|---|---|
| Watch a running process / log file | Monitor |
| Run on a time schedule | Trigger (use `claude trigger create` in skill body) |
| React when user types something | Skill |
| Intercept a tool call before it runs | Hook |

### Monitor content rules
- `command` must be a long-running process (tail, watch, nc listener)
- `description` must explain what Claude should do when a line arrives
- Must NOT make destructive changes — only surface information

## Hook Rules

### Event types supported
| Event | Fires when |
|---|---|
| `PreToolUse` | Before any tool is called |
| `PostToolUse` | After any tool completes |
| `Stop` | When Claude is about to stop responding |
| `SessionStart` | At the beginning of a session |

### Hook content rules
- One matcher per hook entry. The matcher is a regex string; `"Write|Edit"` matches both Write and Edit tool calls with a single entry. Use separate entries only when different hooks scripts are needed for different tools.
- Hook scripts must be idempotent (safe to run multiple times)
- Hook scripts must exit 0 on success, non-zero to block the tool call
- Hook scripts must NOT hang — add a timeout (`timeout 5 ...`)
- Hook scripts read stdin as JSON — always use `jq` to extract fields

### Hook script template
```bash
#!/bin/bash
# Hook: <slug>
# Purpose: <one-line description>
# Event: PreToolUse / PostToolUse
set -euo pipefail

INPUT=$(cat)  # JSON from Claude Code

FIELD=$(echo "$INPUT" | jq -r '.tool_input.<field_name>')

# Your logic here — exit 0 to allow, exit 1 to block (PreToolUse only)
exit 0
```

## Registry Rules

`.engine/registry.json` is the source of truth for usage tracking.

- `usage_count` is incremented by the usage-tracker hook on every skill invocation
- When `usage_count >= threshold` (default 10), engine-usage-tracker fires the migration check
- `status` transitions: `llm` → `proposed` → `migrating` → `code`
- Only the engine may change `status`; users confirm migrations

## Directory layout produced by the engine

```
.claude/
├── skills/
│   └── <slug>/
│       └── SKILL.md
├── hooks/
│   ├── hooks.json
│   └── <slug>.sh
└── monitors/
    └── monitors.json
.engine/
├── plan.json
└── registry.json
```
