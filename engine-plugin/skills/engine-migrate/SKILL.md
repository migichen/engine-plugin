---
name: engine-migrate
description: This skill should be used when the user types "/engine:migrate <slug>", "migrate skill to code", "convert skill to real code", "promote to code", or when the usage tracker has flagged a skill as exceeding its threshold. Proposes a code migration plan for a skill and launches a coding agent after user confirmation.
version: 1.0.0
disable-model-invocation: false
---

# Engine Migrate: Convert a hot skill to real code

A skill has exceeded its usage threshold (default: 10 calls). It is now efficient to convert it from an LLM-orchestrated SKILL.md into a real code implementation.

**This skill never writes code without explicit user confirmation.**

## Step 1 — Identify the candidate

Read `$ARGUMENTS` for the slug. If empty, read `.engine/registry.json` and find the first artifact where `usage_count >= threshold` and `status == "llm"`.

If no candidate found: "No skills are ready for migration yet."

## Step 2 — Load the skill

Read `.claude/skills/<slug>/SKILL.md` in full.

Extract:
- The goal (from frontmatter description)
- All steps
- `$ARGUMENTS` usage
- Any MCP tools or external services referenced

## Step 3 — Propose the migration plan

Present a migration plan to the user:

```
MIGRATION PROPOSAL: <slug>
═══════════════════════════════════════════════
  Goal     : <one-line goal>
  Calls    : <usage_count> (threshold: <threshold>)
  
  Proposed implementation
  ───────────────────────
  Language : <recommended language: bash | python | node>
  Reason   : <why this language fits>
  
  File     : .claude/tools/<slug>/<slug>.<ext>
  
  What the code will do
  ─────────────────────
  1. <Step from SKILL.md → code equivalent>
  2. ...
  
  MCP/External dependencies
  ─────────────────────────
  - <service>: <how it will be called in code>
  
  The SKILL.md stays active alongside the code after migration.
  If requirements change, run /engine:revert <slug> to switch back.
  
  Proceed? (yes / no / later)
═══════════════════════════════════════════════
```

**Wait for explicit user response before proceeding.**

## Step 4 — On user confirmation

Update `.engine/registry.json` for this artifact:
```json
{ "status": "migrating" }
```

Create a migration brief at `.engine/migration-<slug>.md`:

```markdown
# Migration Brief: <slug>

## Goal
<goal from SKILL.md>

## Source skill
`.claude/skills/<slug>/SKILL.md`

## Steps to implement
<numbered list from skill>

## Expected interface
- Input: <what $ARGUMENTS provides>
- Output: <what the skill produces>
- Called by: Claude Code as a tool / hook / cron job

## Integration notes
<MCP servers, env vars, file paths needed>

## Verification checklist
- [ ] Code runs without error on a test input
- [ ] Output matches what the skill used to produce
- [ ] Error handling covers missing inputs
- [ ] The skill's trigger description updated to point to new tool
```

Then instruct: "Launching coding agent to implement `.claude/tools/<slug>/`. When done, run `/engine:verify <slug>` to confirm the migration. The verify step will copy the SKILL.md alongside the code and delete this migration brief. The skill stays live for revert if needed."

## Step 5 — On user decline ("no" or "later")

If "later": Update registry `status` to `proposed`, print: "Noted. This skill will be flagged again at the next usage check."

If "no": Ask "Reset threshold to never propose this again? (yes / no)". If yes, set `threshold: 9999` in registry.

## Step 6 — Verify (post-migration)

Verification is handled by the dedicated `/engine:verify` skill. Direct the user there:

"Run `/engine:verify <slug>` to confirm the implementation and retire the skill."

Do not duplicate the verify flow here.
