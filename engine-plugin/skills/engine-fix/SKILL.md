---
name: engine-fix
description: This skill should be used when the user types "/engine <fix instruction>", says "engine fix <something>", "fix the generated skill", "update the engine output", "engine redo", "revert skill to LLM", or provides a fix instruction after the engine has already run. Applies targeted corrections to engine-generated skills, monitors, or hooks without regenerating everything. Also handles reverting a migrated skill back to LLM.
version: 1.0.0
disable-model-invocation: false
---

# Engine Fix: Apply targeted corrections to generated artifacts

The engine-fix skill receives user instructions (via `$ARGUMENTS`) and applies surgical changes to one or more engine-generated artifacts. It never regenerates everything from scratch unless the user explicitly asks.

## Step 1 — Parse the fix request

Read `$ARGUMENTS`. This is the user's plain-English fix instruction, e.g.:
- `"the send-report skill is missing the recipient field"`
- `"split fetch-data into two skills: one for fetch, one for normalize"`
- `"the daily-cron should run at 9am not 8am"`
- `"hook for Write events is too broad — only match .env files"`

Identify:
1. **Which artifact(s)** are affected (skill slug, monitor name, hook slug)
2. **What kind of fix**: correction, split, merge, rename, delete, add, or revert-to-skill
3. **Whether the fix is clear** — if not, ask one clarifying question before proceeding

## Step 2 — Load the current artifact

Read `.engine/registry.json` to confirm the artifact exists.

Load the artifact file:
- Skill: `.claude/skills/<slug>/SKILL.md`
- Monitor entry in: `.claude/monitors/monitors.json`
- Hook entry in: `.claude/hooks/hooks.json` and `.claude/hooks/<slug>.sh`

If the artifact is not found in the registry, tell the user and stop.

## Step 3 — Apply the fix

### For a skill correction
Edit `.claude/skills/<slug>/SKILL.md` to apply the requested change:
- Do not change the frontmatter `name` unless the user asked for a rename
- Keep the body ≤ 1500 words
- Keep imperative form throughout
- If the fix reveals the skill should be split, ask the user before splitting

### For a skill split
1. Determine two new slugs (ask user to confirm names if unclear)
2. Create two new SKILL.md files in `.claude/skills/<slug-a>/` and `.claude/skills/<slug-b>/`
3. Remove the original `.claude/skills/<original-slug>/SKILL.md`
4. Update `.engine/registry.json`: remove original entry, add two new entries with `usage_count: 0`
5. Report which skills were created and removed

### For a monitor fix
Read `.claude/monitors/monitors.json`, find the entry by `name`, apply the change, write back.

### For a hook fix
- Edit `.claude/hooks/hooks.json` (update matcher, event type, or command)
- Edit `.claude/hooks/<slug>.sh` if the script logic changes
- Re-validate: hook script must exit 0 normally, be idempotent, use `jq` for JSON parsing

### For a revert-to-skill (migrated artifact, design requirements changed)

This applies when an artifact has `status: "code"` and the user wants to switch back to LLM orchestration.

1. Confirm the artifact is `status: "code"` in `.engine/registry.json`. If not, tell the user and stop.
2. Confirm the SKILL.md is still present at `.claude/skills/<slug>/SKILL.md`. It should be — it is never deleted on migration. If it is missing, check `.claude/tools/<slug>/SKILL.md` (the copy made at verify time) and restore it.
3. Ask: "Revert `<slug>` from code to LLM skill? The code at `.claude/tools/<slug>/` will be left in place but inactive. (yes / no)"
4. On yes:
   - Update `.engine/registry.json`: set `"status": "llm"`, remove `"migrated_at"`, reset `"usage_count": 0`
   - Print:
     ```
     REVERTED TO SKILL
     ═══════════════════════════════════════════════
       Skill  : <slug>
       Status : llm (active)
       Code   : .claude/tools/<slug>/  (kept, inactive)
       Skill  : .claude/skills/<slug>/SKILL.md  (now active)

       Edit the skill with /engine <fix> before re-invoking.
       Run /engine:migrate <slug> again when ready to re-migrate.
     ═══════════════════════════════════════════════
     ```
5. On no: do nothing, print "Revert cancelled."

### For a delete
Confirm with the user: `"Are you sure you want to delete '<slug>'? This removes the skill file and registry entry."`
Wait for explicit yes before proceeding.

## Step 4 — Update the registry

After any structural change (split, rename, delete, add), update `.engine/registry.json` to reflect the new state.

- **Adding a new artifact**: use `scripts/init-registry.sh <slug> <type> <goal>` to append the entry safely
- **Updating an existing entry** (rename, correction, status change): edit `.engine/registry.json` directly — `init-registry.sh` only appends new entries and cannot update existing ones
- **Deleting an entry**: remove it directly from `.engine/registry.json`

Preserve existing `usage_count` values when renaming or correcting. Reset to 0 only on split (new artifacts start fresh).

## Step 5 — Confirm the fix

Print a concise diff-style summary:

```
ENGINE FIX APPLIED
═══════════════════════════════════════════════
  Action   : <correction | split | delete | add>
  Affected : <slug(s)>
  Change   : <one-line description of what changed>

  Files modified
  ─────────────
  ~ .claude/skills/<slug>/SKILL.md
  ~ .engine/registry.json

  Run /engine:status to see current artifact state.
═══════════════════════════════════════════════
```

## Additional Resources

- **`references/fix-patterns.md`** — Common fix scenarios with examples
