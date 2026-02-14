#!/usr/bin/env bash
# Initialize a project created from the claude-project-template.
# Usage: ./scripts/init.sh <project-name> [--agents "name1,name2,..."]
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: ./scripts/init.sh <project-name> [--agents \"name1,name2,...\"]"
  echo ""
  echo "Example: ./scripts/init.sh my-awesome-project"
  echo "Example: ./scripts/init.sh my-project --agents \"alpha,bravo,charlie,delta,echo,foxtrot,golf,hotel\""
  exit 1
fi

PROJECT_NAME="$1"
shift

# Parse optional flags
CUSTOM_AGENTS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --agents)
      CUSTOM_AGENTS="$2"
      shift 2
      ;;
    *)
      echo "Unknown flag: $1"
      exit 1
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "Initializing project: $PROJECT_NAME"

# Replace {{PROJECT_NAME}} in all tracked files
cd "$PROJECT_ROOT"
grep -rl '{{PROJECT_NAME}}' --include='*.md' --include='*.json' . | while read -r file; do
  sed -i '' "s/{{PROJECT_NAME}}/$PROJECT_NAME/g" "$file"
  echo "  Updated: $file"
done

# Replace agent names if custom ones provided
if [ -n "$CUSTOM_AGENTS" ]; then
  DEFAULT_AGENTS="rapi, anis, alice, marian, snow-white, blanc, elegg, trony"
  # Format: comma-separated with spaces
  FORMATTED_AGENTS=$(echo "$CUSTOM_AGENTS" | tr ',' '\n' | sed 's/^ *//' | awk '{printf "%s%s", sep, $0; sep=", "}')
  sed -i '' "s/$DEFAULT_AGENTS/$FORMATTED_AGENTS/g" CLAUDE.md
  echo "  Updated agent names in CLAUDE.md"
fi

# Remove README template instructions section (and the --- separator after it)
sed -i '' '/<!-- TEMPLATE INSTRUCTIONS/,/<!-- END TEMPLATE INSTRUCTIONS -->/d' "$PROJECT_ROOT/README.md"
sed -i '' '1{ /^$/d; }' "$PROJECT_ROOT/README.md"
sed -i '' '1{ /^---$/d; }' "$PROJECT_ROOT/README.md"
sed -i '' '1{ /^$/d; }' "$PROJECT_ROOT/README.md"
echo "  Removed: README template instructions section"

# Self-delete
rm -f "$PROJECT_ROOT/scripts/init.sh"
echo "  Removed: scripts/init.sh"

# Stage changes
git add -A
echo ""
echo "Done! Next steps:"
echo "  1. Delete the 'First-Time Setup' section from CLAUDE.md"
echo "  2. Fill in docs/ARCHITECTURE.md with your project's architecture"
echo "  3. Commit the initialization"
