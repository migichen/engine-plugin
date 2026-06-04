---
name: engine-verify
description: This skill should be used when the user types "/engine:verify <slug>", "verify the migration", "confirm migration worked", "check if skill was migrated", or "mark migration complete". Verifies that a migrated skill's code implementation works correctly, then archives the original SKILL.md and marks the artifact as fully migrated.
version: 1.0.0
disable-model-invocation: false
---

# Engine Verify: Confirm and finalize a code migration

A coding agent has implemented a code replacement for a skill. This skill confirms the implementation works, then retires the SKILL.md and updates the registry.

**This skill never archives the original skill without explicit user confirmation.**

## Step 1 — Identify the candidate

Read `$ARGUMENTS` for the slug. If empty, read `.engine/registry.json` and find the first artifact where `status == "migrating"`.

If no candidate found: "No skills are currently in the migrating state. Run `/engine:migrate <slug>` first."

## Step 2 — Check the implementation exists

Verify `.claude/tools/<slug>/` exists and contains at least one file.

If the directory does not exist or is empty:
- Print: "No implementation found at `.claude/tools/<slug>/`. The coding agent may not have finished. Check its output before verifying."
- Stop.

## Step 3 — Ask the user to confirm

Print the migration brief from `.engine/migration-<slug>.md` if it exists (summarize — do not print the full file).

Ask: "Does the new implementation at `.claude/tools/<slug>/` work correctly? (yes / no)"

Wait for the user's answer before proceeding.

## Step 4 — On "yes": finalize the migration

1. Update `.engine/registry.json` for this artifact:
   - Set `"status": "code"`
   - Record `"migrated_at": "<ISO timestamp>"`

2. Archive the original skill:
   - Create `.engine/archive/` if it does not exist
   - Move `.claude/skills/<slug>/SKILL.md` to `.engine/archive/<slug>.SKILL.md`
   - Remove the now-empty `.claude/skills/<slug>/` directory

3. Delete the migration brief if it exists: `.engine/migration-<slug>.md`

4. Print confirmation:

```
ENGINE VERIFY COMPLETE
═══════════════════════════════════════════════
  Skill    : <slug>
  Status   : code ✓
  Archived : .engine/archive/<slug>.SKILL.md
  Tool     : .claude/tools/<slug>/

  The LLM skill is retired. The code implementation is now active.
═══════════════════════════════════════════════
```

## Step 5 — On "no": keep the skill active

Update `.engine/registry.json` for this artifact:
- Revert `"status": "llm"`

Print: "Migration rolled back. `<slug>` is still running as an LLM skill. Fix the implementation and run `/engine:verify <slug>` again when ready."
