# Fix Patterns

Common `/engine <fix>` scenarios and how engine-fix handles them.

**Every pattern ends with two mandatory steps** (not repeated in each section below):
1. Update the relevant section of `DESIGN.md` to match the fix — it is the source of truth.
2. Commit all changed files together: `git commit -m "engine fix: <description>"`

## Pattern 1 — Correction (most common)

**User says**: `"the send-report skill should also CC the manager"`

**What to do**:
1. Open `.claude/skills/send-report/SKILL.md`
2. Find the step that mentions recipient/email
3. Add "CC the manager address from `$ENGINE_MANAGER_EMAIL` or ask user if not set"
4. Write the file back

**Do NOT**: Rewrite unrelated steps, change the description trigger, or reset usage_count.

**DESIGN.md**: Edit the relevant sentence in the `## Daily report` (or equivalent) section to mention the CC requirement.

---

## Pattern 2 — Trigger fix

**User says**: `"the send-report skill fires too often — only trigger it when user says 'send report now'"`

**What to do**:
1. Open the frontmatter `description` field
2. Replace/narrow the trigger phrases to match the user's intent
3. Warn user: "Narrower trigger may mean Claude auto-invokes it less — is that intended?"

**DESIGN.md**: Update the trigger description in the goal section to reflect the narrower condition.

---

## Pattern 3 — Split

**User says**: `"fetch-and-normalize is doing too much — split it"`

**What to do**:
1. Propose names: `fetch-raw-data` and `normalize-data` — confirm with user
2. Divide the steps: Steps 1-3 → fetch skill; Steps 4-6 → normalize skill
3. Add dependency: normalize's description should say it assumes raw data already fetched
4. Remove original skill file and registry entry
5. Add two new registry entries

**DESIGN.md**: Replace the single goal section for `fetch-and-normalize` with two new subsections — one for `fetch-raw-data`, one for `normalize-data`.

---

## Pattern 4 — Merge

**User says**: `"fetch-data and validate-data are always called together, merge them"`

**What to do**:
1. Check: merged skill should still be ≤ 7 steps. If > 7, push back and suggest a sub-agent instead.
2. Combine SKILL.md bodies, keeping one clear trigger description
3. Keep the lower of the two usage_counts (conservative)
4. Remove both originals, create merged skill

**DESIGN.md**: Collapse the two goal sections into one combined section under the merged skill's name.

---

## Pattern 5 — Schedule change

**User says**: `"the daily-report monitor should trigger at 9am not 8am"`

**What to do**:
1. Note: monitors.json watches processes, not schedules
2. Check if this item is a `claude trigger` (schedule) rather than a monitor
3. If it's in the skill body as a `claude trigger create --schedule ...` command, update the cron expression
4. If it's a monitors.json entry with a polling command, explain the distinction and ask which they want

**DESIGN.md**: Update the time mentioned in the goal section (e.g., "every morning at 8am" → "every morning at 9am").

**Cron quick reference**:
| Expression | Meaning |
|---|---|
| `0 9 * * *` | Every day at 9:00 AM |
| `0 9 * * 1-5` | Weekdays at 9:00 AM |
| `*/15 * * * *` | Every 15 minutes |
| `0 9 * * 1` | Every Monday at 9:00 AM |

---

## Pattern 6 — Hook scope

**User says**: `"the write hook is too broad — only match .env files"`

**What to do**:
1. Open `.claude/hooks/hooks.json`
2. Find the `PreToolUse` / `PostToolUse` entry with matcher `"Write|Edit"` or similar
3. Change the hook command to check the file path: `jq -r '.tool_input.file_path'` and exit early if not `.env`
4. Update `.claude/hooks/<slug>.sh` with:

```bash
FILE=$(echo "$INPUT" | jq -r '.tool_input.file_path // ""')
if [[ "$FILE" != *".env"* ]]; then
  exit 0  # Not an .env file — allow through
fi
# ... rest of hook logic
```

**DESIGN.md**: Narrow the hook description in the design — e.g., "Intercept all Write calls" → "Intercept Write calls to `.env` files".

---

## Pattern 7 — Delete

**User says**: `"remove the archive-logs skill, we don't need it"`

**What to do**:
1. Confirm: `"Remove archive-logs (usage count: N)? This cannot be undone. Yes/No?"`
2. On yes: `rm -rf .claude/skills/archive-logs/`
3. Remove entry from `.engine/registry.json`
4. Report: `"Deleted archive-logs. Registry updated."`

**DESIGN.md**: Remove the `## Archive logs` (or equivalent) goal section entirely.

---

## Pattern 8 — Add new skill mid-session

**User says**: `"also add a skill to notify Slack when the report is sent"`

**What to do**:
1. Check if a Slack MCP server is configured (`.mcp.json` or `settings.json`)
2. If not: ask "Do you have a Slack MCP server configured? Without it, the skill can only instruct Claude to compose a message — it can't send automatically."
3. Create `notify-slack/SKILL.md` following engine-run's artifact rules
4. Add to registry

**DESIGN.md**: Append a new goal section describing the Slack notifier goal in plain terms.

---

## Pattern 9 — Revert to skill (requirements changed)

**User says**: `"the post-pr-comment code doesn't handle our new monorepo layout, revert it to a skill"`

**What to do**:
1. Confirm `status == "code"` in registry. If not, tell user.
2. Check `.claude/skills/<slug>/SKILL.md` exists (it always should — it is never deleted).
   - If missing, restore from `.claude/tools/<slug>/SKILL.md` (the copy made at verify time).
3. Confirm with user before changing status.
4. On yes: update registry to `status: "llm"`, remove `migrated_at`, reset `usage_count: 0`.
5. Leave `.claude/tools/<slug>/` in place — the code is not deleted, just inactive.
6. Advise user to update the skill body with `/engine <fix>` to reflect the new requirements before re-invoking.

**DESIGN.md**: Add a note in the goal section: e.g., "*(reverted to LLM skill — code implementation at `.claude/tools/<slug>/` is inactive; requirements changed: <brief reason>)*"

**Do NOT**: delete the code directory — the user may want to re-migrate later once the code is updated.

---

## When to refuse a fix

- **Fix makes a skill too large** (> 1500 words body): Split instead, ask user which split to use
- **Fix introduces code**: Skills must be LLM instructions only — redirect to the migration path
- **Fix deletes registry without confirmation**: Always confirm destructive operations
- **Fix merges two skills with different tool requirements**: Warn about context and confirm
