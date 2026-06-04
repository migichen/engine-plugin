---
name: engine-run
description: This skill should be used when the user types "/engine" (with no arguments or only a DESIGN.md path), wants to "run the engine", "initialize engine", "generate skills from design", "build tools from DESIGN.md", or says "engine go". Reads DESIGN.md and generates Claude Code skills, monitors, and hooks — no code, pure LLM orchestration.
version: 1.0.0
disable-model-invocation: false
---

# Engine: Design → Skills/Tools/Crons

The engine reads `DESIGN.md` from the current directory (or the path in `$ARGUMENTS`) and decomposes the design into small, single-purpose Claude Code artifacts: **skills**, **monitors (crons)**, and **hooks**. No code is generated — every artifact is an LLM-driven SKILL.md or a hooks/monitors JSON entry.

## Phase 0 — Locate the design file

```
DESIGN_FILE = $ARGUMENTS if $ARGUMENTS else "DESIGN.md"
```

Read `DESIGN_FILE`. If it does not exist:
- Ask the user: "No DESIGN.md found. Please provide a path or create the file."
- Stop.

## Phase 1 — Parse and decompose the design

Read the full text of `DESIGN_FILE`.

Call `scripts/decompose.sh` to extract a structured plan:
```bash
bash .claude/skills/engine-run/scripts/decompose.sh "$DESIGN_FILE"
```

The script writes `.engine/plan.json` (see references/plan-schema.md for format).

If the script is not available or fails, fall back to in-context decomposition:

Mentally decompose the design into the smallest independent goals. For each goal ask:

| Question | Implication |
|---|---|
| Is this one clear action a user or scheduler can trigger? | → Candidate skill |
| Does it need to happen on a schedule? | → Candidate monitor/cron |
| Does it need to intercept a Claude tool call? | → Candidate hook |
| Does it depend on another goal being done first? | → Note the dependency |
| Is the goal too big (involves multiple unrelated actions)? | → Split further |

**Splitting rule**: If a proposed skill answers "yes" to more than one unrelated action, split it. Each skill must serve exactly one goal.

## Phase 2 — Ambiguity check

Before creating anything, review `.engine/plan.json` (or the mental decomposition).

For each item, check:
1. Is the trigger/description specific enough to avoid false positives?
2. Are the required tools/MCP servers available? (check `.mcp.json`, `settings.json`)
3. Is there a circular dependency between items?
4. Is any item underspecified (e.g., "handle errors" with no error type)?

If **any** ambiguity is found:
- List all ambiguous items clearly
- Ask the user to clarify **all of them in one message** before proceeding
- Do NOT generate partial artifacts while ambiguity remains

## Phase 3 — Generate artifacts

For each item in the plan:

### Creating a Skill

Create `.claude/skills/<slug>/SKILL.md`:

```markdown
---
name: <slug>
description: This skill should be used when <specific trigger phrase>. <one-line purpose>
version: 1.0.0
---

# <Title>

<Single-paragraph purpose>

## Steps

1. <Step 1 — imperative form>
2. <Step 2>
...

## Inputs

- $ARGUMENTS: <what the user provides>

## Output

<What the user sees or what file is written>
```

**Constraints**:
- Body < 1500 words
- One goal only
- No code blocks — describe actions for LLM to perform using available tools
- Use imperative form throughout

### Creating a Monitor (process watcher)

Use a monitor when the goal is to **watch a running process or log stream** (e.g., tail a log file, listen on a port). Monitors are long-running commands that surface lines to Claude.

Append to `.claude/monitors/monitors.json` (create if absent):

```json
{
  "name": "<slug>",
  "command": "tail -f /path/to/logfile",
  "description": "<what Claude should do when a line arrives, e.g. 'alert user if ERROR appears'>",
  "when": "always"
}
```

### Creating a Scheduled Skill (cron/trigger)

Use a scheduled skill when the goal is to **run something on a time schedule** (e.g., every morning, every 15 minutes). Do NOT use monitors.json for schedules.

Instead, create a normal skill and include a setup instruction in its body:

```
In your Steps section, add as Step 1:
  "If this skill has not been scheduled yet, run:
   claude trigger create --schedule '0 8 * * *' --command '/engine:<slug>'
   Then confirm: 'Scheduled. This will run daily at 8am.'"
```

This distinction is enforced by `artifact-rules.md`. When in doubt: monitors watch, skills act, schedules are skills with a trigger.

### Creating a Hook

Append to `.claude/hooks/hooks.json` (create if absent) using the hooks object format:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "<ToolName>",
        "hooks": [
          {
            "type": "command",
            "command": "bash .claude/hooks/<slug>.sh"
          }
        ]
      }
    ]
  }
}
```

Create the companion shell script `.claude/hooks/<slug>.sh` with the hook logic described in plain English as comments plus a `jq` command to extract the relevant field.

## Phase 4 — Write the usage registry

After all artifacts are created, update `.engine/registry.json`:

```json
{
  "generated_at": "<ISO timestamp>",
  "design_file": "<path>",
  "artifacts": [
    {
      "type": "skill|monitor|hook",
      "slug": "<slug>",
      "goal": "<one-line goal from DESIGN.md>",
      "usage_count": 0,
      "threshold": 10,
      "status": "llm"
    }
  ]
}
```

Run `scripts/init-registry.sh` to create this file, or write it directly.

## Phase 5 — Commit the initial workspace state

After all artifacts and the registry are written, commit everything to git so future fixes can be tracked as diffs against the initial generation:

```bash
git add DESIGN.md .engine/ .claude/
git commit -m "engine: initial generation from <design_file>"
```

If git is not initialized in the project directory, initialize it first:
```bash
git init
git add DESIGN.md .engine/ .claude/
git commit -m "engine: initial generation from <design_file>"
```

This establishes `DESIGN.md` + all artifacts as the baseline. Every subsequent `/engine <fix>` will commit its changes on top, giving a full history of design evolution.

## Phase 6 — Summary report

Print a summary table:

```
ENGINE COMPLETE
═══════════════════════════════════════════════
  Skills created   : N
  Monitors created : N
  Hooks created    : N
  Ambiguities asked: N (0 = all clear)

  Artifacts
  ─────────────────────────────────────────────
  /engine:skill-name   — <one-line goal>
  ...

  Usage tracking active. Run /engine:status to see counts.
  When a skill hits 10 uses, engine will propose code migration.
═══════════════════════════════════════════════
```

## Additional Resources

- **`references/plan-schema.md`** — JSON schema for `.engine/plan.json`
- **`references/artifact-rules.md`** — Rules for skill/monitor/hook sizing
- **`scripts/decompose.sh`** — Bash helper that extracts goals from DESIGN.md
- **`scripts/init-registry.sh`** — Creates `.engine/registry.json`
