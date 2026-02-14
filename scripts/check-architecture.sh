#!/usr/bin/env bash
# Verify docs/ARCHITECTURE.md is updated when code files change.
# Used by `make pr-check` before creating a PR.
set -euo pipefail

BASE_BRANCH="${1:-main}"

# Get files changed on this branch vs base
DIFF_FILES=$(git diff --name-only "$BASE_BRANCH"...HEAD 2>/dev/null \
  || git diff --name-only "$BASE_BRANCH")

if [ -z "$DIFF_FILES" ]; then
  echo "No changes detected vs $BASE_BRANCH."
  exit 0
fi

# Check if any code files changed
CODE_CHANGED=false
while IFS= read -r f; do
  case "$f" in
    *.py|*.html|*.js|*.yaml|*.yml|docker-compose*|nginx*|Makefile)
      CODE_CHANGED=true; break ;;
  esac
done <<< "$DIFF_FILES"

if [ "$CODE_CHANGED" = true ]; then
  if ! echo "$DIFF_FILES" | grep -q "^docs/ARCHITECTURE.md$"; then
    echo "ERROR: Code files changed but docs/ARCHITECTURE.md was not updated."
    echo ""
    echo "Read docs/ARCHITECTURE.md, update it to reflect your changes, then try again."
    echo "If your change truly doesn't affect the architecture (e.g. a bug fix with"
    echo "no interface changes), add a trivial update (e.g. a date comment) to pass."
    exit 1
  fi
fi

echo "PR check passed."
