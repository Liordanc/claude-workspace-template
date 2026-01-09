#!/bin/bash
# validate-structure.sh
# Validates workspace structure consistency
# Returns exit 0 (success with warnings) - never blocks operations

PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
WARNINGS=0

echo "=== Workspace Structure Validation ==="

# Check all clients have _master.md
echo ""
echo "Checking client documentation..."
for client_dir in "$PROJECT_DIR"/CLIENTS/*/; do
    client_name=$(basename "$client_dir")

    # Skip templates and hidden folders
    [[ "$client_name" == "_templates" ]] && continue
    [[ "$client_name" == ".*" ]] && continue

    if [[ ! -f "$client_dir/_master.md" ]]; then
        echo "  [WARN] Missing _master.md in CLIENTS/$client_name/"
        WARNINGS=$((WARNINGS + 1))
    fi
done

# Check hub files exist
echo ""
echo "Checking hub files..."
HUB_FILES=(
    "_system/knowledge_graph/skill-map.md"
    "_system/knowledge_graph/client-map.md"
    "_system/knowledge_graph/mcp-map.md"
)

for hub in "${HUB_FILES[@]}"; do
    if [[ ! -f "$PROJECT_DIR/$hub" ]]; then
        echo "  [WARN] Missing hub file: $hub"
        WARNINGS=$((WARNINGS + 1))
    fi
done

# Check Foam templates exist
echo ""
echo "Checking Foam templates..."
if [[ ! -d "$PROJECT_DIR/.foam/templates" ]]; then
    echo "  [WARN] Missing .foam/templates/ directory"
    WARNINGS=$((WARNINGS + 1))
fi

# Check VS Code settings for Foam
echo ""
echo "Checking VS Code settings..."
if [[ ! -f "$PROJECT_DIR/.vscode/settings.json" ]]; then
    echo "  [WARN] Missing .vscode/settings.json"
    WARNINGS=$((WARNINGS + 1))
fi

# Summary
echo ""
echo "=== Validation Complete ==="
if [[ $WARNINGS -eq 0 ]]; then
    echo "All checks passed!"
else
    echo "Found $WARNINGS warning(s) - review recommended"
fi

# Always exit 0 (warn-only mode)
exit 0
