#!/usr/bin/env bash
# scripts/init-registry.sh
# Creates or updates .engine/registry.json with artifact entries.
# Usage: bash init-registry.sh <slug> <type> <goal>
#   type: skill | monitor | hook
#   goal: quoted one-line goal string
# If registry.json exists, appends the new entry (does not overwrite existing).
set -euo pipefail

SLUG="${1:-}"
TYPE="${2:-skill}"
GOAL="${3:-}"
OUTPUT_DIR=".engine"
REGISTRY="$OUTPUT_DIR/registry.json"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date +"%Y-%m-%dT%H:%M:%SZ")

if [[ -z "$SLUG" ]]; then
  echo "Usage: init-registry.sh <slug> <type> <goal>" >&2
  exit 1
fi

mkdir -p "$OUTPUT_DIR"

LOCKFILE="$OUTPUT_DIR/.registry.lock"

NEW_ENTRY=$(cat <<EOF
{
  "type": "$TYPE",
  "slug": "$SLUG",
  "goal": "$GOAL",
  "usage_count": 0,
  "threshold": 10,
  "status": "llm",
  "created_at": "$TIMESTAMP"
}
EOF
)

(
flock -x 200
if [[ ! -f "$REGISTRY" ]]; then
  # Create fresh registry
  cat > "$REGISTRY" <<EOF
{
  "generated_at": "$TIMESTAMP",
  "design_file": "DESIGN.md",
  "artifacts": [
    $NEW_ENTRY
  ]
}
EOF
  echo "Registry created: $REGISTRY"
else
  # Append entry using Python (jq may not be available everywhere)
  python3 - "$REGISTRY" "$NEW_ENTRY" <<'PYEOF'
import sys, json
registry_path = sys.argv[1]
new_entry = json.loads(sys.argv[2])

with open(registry_path, 'r') as f:
    reg = json.load(f)

# Check for duplicate slug
slugs = [a['slug'] for a in reg.get('artifacts', [])]
if new_entry['slug'] in slugs:
    print(f"Entry '{new_entry['slug']}' already exists — skipping", file=sys.stderr)
    sys.exit(0)

reg.setdefault('artifacts', []).append(new_entry)

with open(registry_path, 'w') as f:
    json.dump(reg, f, indent=2)

print(f"Added '{new_entry['slug']}' to registry")
PYEOF
fi
) 200>"$LOCKFILE"
