---
name: engine-status
description: This skill should be used when the user types "/engine:status", "show engine status", "engine stats", "how many times was skill X called", or "show usage counts". Reads .engine/registry.json and displays a summary of all generated artifacts, their usage counts, and migration readiness.
version: 1.0.0
disable-model-invocation: false
---

# Engine Status: Display artifact registry

Read `.engine/registry.json`. If it does not exist, print: "No engine artifacts found. Run `/engine` first."

## Display format

Print a formatted table:

```
ENGINE STATUS
═══════════════════════════════════════════════════════════
  Generated : <generated_at>
  Design    : <design_file>

  Artifact                Type     Uses  Threshold  Status
  ─────────────────────────────────────────────────────────
  send-daily-report       skill      3    10         llm
  fetch-github-issues     skill     11    10         ⚠ READY TO MIGRATE
  normalize-data          skill      7    10         llm
  watch-build-errors      monitor    0    —          llm
  pre-write-validator     hook       4    10         llm
  archive-logs            skill      —    —          ✓ MIGRATED
  notify-slack            skill      2    10         ◷ MIGRATION PROPOSED
  post-pr-comment         skill      —    —          ⟳ MIGRATING
  ─────────────────────────────────────────────────────────
  Total: 8 artifacts   |  1 ready for migration  |  1 migrated

  ⚠ fetch-github-issues has exceeded the threshold.
    Run /engine:migrate fetch-github-issues to convert to code.
═══════════════════════════════════════════════════════════
```

## Status key

| Status | Display | Meaning |
|---|---|---|
| `llm` | (blank or count) | Running as pure LLM skill — no code |
| `llm` + over threshold | `⚠ READY TO MIGRATE` | Usage count has exceeded threshold |
| `proposed` | `◷ MIGRATION PROPOSED` | Migration proposed, waiting for user decision |
| `migrating` | `⟳ MIGRATING` | Coding agent is writing the implementation |
| `code` | `✓ MIGRATED` | Code implementation is active; original SKILL.md kept alongside for revert |

Highlight (`⚠`) any artifact where `usage_count >= threshold` and `status == "llm"`.
Show `◷`, `⟳`, or `✓` indicators for `proposed`, `migrating`, and `code` statuses respectively.
For `status == "code"`, show `—` in the Uses column (usage tracking is inactive).

## If no artifacts exceed threshold

Print: "All artifacts are within usage thresholds. No migrations pending."
