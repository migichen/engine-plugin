# Plan Schema — `.engine/plan.json`

The engine writes this file after decomposing `DESIGN.md`. It is the contract between Phase 1 (decompose) and Phase 3 (generate).

## Top-level shape

```json
{
  "design_file": "DESIGN.md",
  "parsed_at": "2026-06-05T10:00:00Z",
  "items": [ /* array of PlanItem */ ],
  "ambiguities": [ /* array of AmbiguityItem — empty if none */ ]
}
```

## PlanItem

```json
{
  "slug": "send-daily-report",
  "title": "Send Daily Report",
  "goal": "Compile outstanding issues and email a summary every morning",
  "artifact_type": "skill" | "monitor" | "hook",
  "trigger": "user runs /engine:send-daily-report, or schedule 0 8 * * *",
  "dependencies": ["fetch-issues"],
  "tools_needed": ["gmail-mcp", "github-mcp"],
  "ambiguous": false,
  "ambiguity_reason": null
}
```

### Fields

| Field | Required | Description |
|---|---|---|
| `slug` | yes | kebab-case identifier, becomes skill/hook name |
| `title` | yes | Human-readable name |
| `goal` | yes | Single sentence: what this artifact accomplishes |
| `artifact_type` | yes | `skill`, `monitor`, or `hook` |
| `trigger` | yes | What causes this to run |
| `dependencies` | no | Other slugs this depends on |
| `tools_needed` | no | MCP servers or Claude tools required |
| `ambiguous` | yes | `true` if needs user clarification |
| `ambiguity_reason` | if ambiguous | Plain English question to ask the user |

## AmbiguityItem

```json
{
  "slug": "handle-errors",
  "question": "Which errors should be handled? Network errors only, or also validation errors?",
  "blocking": true
}
```

All items with `ambiguous: true` must be resolved before Phase 3 begins.

## Decomposition heuristics

The engine uses these rules when deciding how to split goals:

1. **One trigger → one skill.** If two different events should trigger different behavior, create two skills.
2. **One output → one skill.** If an action writes to multiple unrelated destinations, split by destination.
3. **Max 5 steps.** Skills with more than 5 logical steps should be split or use a sub-agent.
4. **No conditional branching across skills.** If a skill does X *or* Y depending on input, split into two skills triggered differently.
5. **Monitors watch, skills act.** A monitor only observes and notifies; it never modifies state itself.
6. **Hooks intercept, not orchestrate.** A hook reacts to one specific tool event; it does not chain multiple tool calls.
