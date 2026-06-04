#!/usr/bin/env bash
# hooks/track-engine-usage.sh
# PostToolUse hook — fires after every tool call.
# Detects when an engine-generated skill was invoked and increments its usage_count.
# Also checks if any skill has hit the threshold and prints a migration notice.
set -uo pipefail

INPUT=$(cat)

# Extract tool name and any skill slug from the tool call
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // ""' 2>/dev/null || echo "")
TOOL_INPUT=$(echo "$INPUT" | jq -r '.tool_input // {}' 2>/dev/null || echo "{}")

# We track Skill tool invocations
if [[ "$TOOL_NAME" != "Skill" && "$TOOL_NAME" != "skill" ]]; then
  exit 0
fi

SKILL_SLUG=$(echo "$TOOL_INPUT" | jq -r '.skill // .name // ""' 2>/dev/null || echo "")

if [[ -z "$SKILL_SLUG" ]]; then
  exit 0
fi

REGISTRY=".engine/registry.json"

if [[ ! -f "$REGISTRY" ]]; then
  exit 0
fi

# Increment usage count using Python (reliable cross-platform)
python3 - "$REGISTRY" "$SKILL_SLUG" <<'PYEOF'
import sys, json, os

registry_path = sys.argv[1]
slug = sys.argv[2]

try:
    with open(registry_path, 'r') as f:
        reg = json.load(f)
except Exception:
    sys.exit(0)

updated = False
for artifact in reg.get('artifacts', []):
    if artifact.get('slug') == slug and artifact.get('status') == 'llm':
        artifact['usage_count'] = artifact.get('usage_count', 0) + 1
        updated = True

        # Check threshold
        if artifact['usage_count'] >= artifact.get('threshold', 10):
            print(f"\n⚡ ENGINE NOTICE: Skill '{slug}' has been called {artifact['usage_count']} times.")
            print(f"   Run /engine:migrate {slug} to convert it to real code.")

        break

if updated:
    with open(registry_path, 'w') as f:
        json.dump(reg, f, indent=2)

PYEOF

exit 0
