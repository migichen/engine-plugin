---
name: engine-usage-tracker
description: This skill should be used when the user asks "how does engine track usage", "why is the skill being migrated", "what triggers code migration", "show me which skills are hot", or "explain the threshold system". Explains the usage tracking mechanism and helps users understand migration triggers.
version: 1.0.0
disable-model-invocation: false
---

# Engine Usage Tracker

The engine tracks how many times each generated skill is invoked. When a skill is called more than `threshold` times (default: 10), it is considered "hot" — meaning it is used enough that a real code implementation would be faster, more reliable, and cheaper to run.

## How tracking works

1. A `PostToolUse` hook (`track-engine-usage.sh`) fires every time a `Skill` tool call completes
2. The hook reads the skill's slug from the tool call input
3. It increments `usage_count` in `.engine/registry.json`
4. If `usage_count >= threshold`, it prints a migration notice in the terminal

## Viewing current counts

Run `/engine:status` to see all artifacts, their call counts, and migration readiness.

## Understanding the threshold

The default threshold of 10 is intentionally low. The reasoning:

- Fewer than 10 calls: The LLM approach is fine — flexibility matters more than speed
- 10+ calls: The pattern is established; code is more predictable and reproducible
- The user always confirms before migration begins

## Changing the threshold

To change the threshold for a specific artifact, edit `.engine/registry.json`:

```json
{
  "slug": "my-skill",
  "threshold": 25
}
```

To disable migration prompts for a skill entirely, set `"threshold": 9999`.

## Migration flow summary

```
skill called 10+ times
        ↓
hook prints ⚡ NOTICE
        ↓
user runs /engine:migrate <slug>
        ↓
engine shows migration plan
        ↓
user says "yes"
        ↓
registry status → "migrating"
coding agent writes the tool
        ↓
user runs /engine:verify <slug>
        ↓
skill archived, code takes over
```
