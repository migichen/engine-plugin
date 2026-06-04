#!/usr/bin/env bash
# scripts/increment-usage.sh
# Manually increment usage_count for a skill in .engine/registry.json
# Usage: bash increment-usage.sh <slug> [amount]
set -euo pipefail

SLUG="${1:-}"
AMOUNT="${2:-1}"
REGISTRY=".engine/registry.json"

if [[ -z "$SLUG" ]]; then
  echo "Usage: increment-usage.sh <slug> [amount]" >&2
  exit 1
fi

if [[ ! -f "$REGISTRY" ]]; then
  echo "No registry found at $REGISTRY" >&2
  exit 1
fi

python3 - "$REGISTRY" "$SLUG" "$AMOUNT" <<'PYEOF'
import sys, json

registry_path, slug, amount = sys.argv[1], sys.argv[2], int(sys.argv[3])

with open(registry_path, 'r') as f:
    reg = json.load(f)

found = False
for artifact in reg.get('artifacts', []):
    if artifact.get('slug') == slug:
        found = True
        if artifact.get('status') != 'llm':
            print(f"Skipping '{slug}': status is '{artifact.get('status')}', only 'llm' artifacts are tracked", file=sys.stderr)
            sys.exit(0)
        old = artifact.get('usage_count', 0)
        artifact['usage_count'] = old + amount
        threshold = artifact.get('threshold', 10)
        print(f"Updated '{slug}': {old} → {artifact['usage_count']} (threshold: {threshold})")
        if artifact['usage_count'] >= threshold:
            print(f"⚡ '{slug}' has hit the migration threshold!")
        break

if not found:
    print(f"Slug '{slug}' not found in registry", file=sys.stderr)
    sys.exit(1)

with open(registry_path, 'w') as f:
    json.dump(reg, f, indent=2)
PYEOF
