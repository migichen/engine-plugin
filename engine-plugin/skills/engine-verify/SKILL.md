---
name: engine-verify
description: This skill should be used when the user types "/engine:verify <slug>", "verify the migration", "confirm migration worked", "check if skill was migrated", or "mark migration complete". Verifies that a migrated skill's code implementation works correctly, keeps the original SKILL.md alongside the code, and marks the artifact as fully migrated.
version: 1.0.0
disable-model-invocation: false
---

# Engine Verify: Confirm and finalize a code migration

A coding agent has implemented a code replacement for a skill. This skill confirms the implementation works, then marks the artifact as migrated.

The original SKILL.md is **kept alongside the code** at `.claude/tools/<slug>/SKILL.md`. This means:
- If the design requirement changes and the code no longer fits, the skill body is right there to restore.
- The active SKILL.md at `.claude/skills/<slug>/SKILL.md` remains in place — it is never deleted.

**This skill never changes status without explicit user confirmation.**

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

2. Copy the SKILL.md alongside the code:
   - Copy `.claude/skills/<slug>/SKILL.md` to `.claude/tools/<slug>/SKILL.md`
   - Do NOT delete or move the original at `.claude/skills/<slug>/SKILL.md` — it stays active in case a revert is needed later

3. Delete the migration brief if it exists: `.engine/migration-<slug>.md`

4. Commit all changes:

```bash
git add .engine/registry.json .claude/tools/<slug>/SKILL.md
git commit -m "engine: migrate <slug> to code"
```

5. Print confirmation:

```
ENGINE VERIFY COMPLETE
═══════════════════════════════════════════════
  Skill    : <slug>
  Status   : code ✓
  Tool     : .claude/tools/<slug>/
  Skill    : .claude/skills/<slug>/SKILL.md  (kept — revert with /engine:revert <slug>)

  The code implementation is now active.
  The original LLM skill is preserved alongside the code.
  If requirements change, run /engine:revert <slug> to switch back.
═══════════════════════════════════════════════
```

## Step 5 — On "no": keep the skill active

Update `.engine/registry.json` for this artifact:
- Revert `"status": "llm"`

Print: "Migration rolled back. `<slug>` is still running as an LLM skill. Fix the implementation and run `/engine:verify <slug>` again when ready."
