#!/usr/bin/env bash
# PreToolUse hook: blocks Edit/Write calls targeting files in the main checkout.
# Agents must work from a .worktrees/ directory.
#
# IMPORTANT: Claude Code treats non-zero exit as a non-blocking error that
# ALLOWS the tool call through. To fail closed, this hook must ALWAYS exit 0
# with deny JSON when something goes wrong. The EXIT trap ensures this.

# --- Fail-safe trap ---
# If the script crashes for any reason (python3 missing, git lock held, etc.),
# emit a deny response instead of exiting non-zero (which would silently allow).
_hook_done=false
on_exit() {
  if ! $_hook_done; then
    # Use echo (a bash builtin) instead of cat to avoid depending on external commands
    echo '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"ERROR: Worktree enforcement hook crashed unexpectedly. Denying edit as a safety measure."}}'
  fi
  # Always exit 0 so Claude Code processes our JSON output
  exit 0
}
trap on_exit EXIT

set -euo pipefail

# Read tool input from stdin
INPUT=$(cat)

# Extract file_path from tool input (using python3 instead of jq for portability)
FILE_PATH=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('tool_input',{}).get('file_path',''))")

# If no file_path (shouldn't happen for Edit/Write), allow
if [ -z "$FILE_PATH" ]; then
  _hook_done=true
  exit 0
fi

# Resolve project root via git (works from both main checkout and worktrees)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GIT_COMMON_DIR="$(cd "$SCRIPT_DIR" && git rev-parse --git-common-dir 2>/dev/null)"
if [ -z "$GIT_COMMON_DIR" ]; then
  # Cannot determine project root — fail safe by denying
  _hook_done=true
  cat <<'ERR'
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "deny",
    "permissionDecisionReason": "ERROR: Worktree enforcement hook cannot determine project root (not in a git repo?). Denying edit as a safety measure."
  }
}
ERR
  exit 0
fi

# Resolve relative GIT_COMMON_DIR to absolute.
# git rev-parse --git-common-dir returns a path relative to the CWD where it ran
# (SCRIPT_DIR via the subshell), but the outer shell's CWD may differ. Prepend
# SCRIPT_DIR for relative paths so dirname+cd resolves correctly.
if [[ "$GIT_COMMON_DIR" != /* ]]; then
  GIT_COMMON_DIR="$SCRIPT_DIR/$GIT_COMMON_DIR"
fi
PROJECT_ROOT="$(cd "$(dirname "$GIT_COMMON_DIR")" && pwd)"

# Resolve file_path to absolute (handle relative paths)
if [[ "$FILE_PATH" != /* ]]; then
  CWD=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('cwd',''))")
  if [ -n "$CWD" ]; then
    FILE_PATH="$CWD/$FILE_PATH"
  fi
fi

# Normalize: resolve ../ components (use env var to avoid injection via crafted paths)
FILE_PATH=$(FILE_PATH="$FILE_PATH" python3 -c "import os; print(os.path.normpath(os.environ['FILE_PATH']))")

# Check: is the file inside the project root?
if [[ "$FILE_PATH" != "$PROJECT_ROOT"/* ]]; then
  # File is outside the project — pass through
  _hook_done=true
  exit 0
fi

# Check: is the file inside .worktrees/?
if [[ "$FILE_PATH" == "$PROJECT_ROOT/.worktrees"/* ]]; then
  # File is in a worktree — auto-allow (bypasses permission prompt)
  _hook_done=true
  cat <<'ALLOW'
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "allow"
  }
}
ALLOW
  exit 0
fi

# File is inside project root but NOT in a worktree — DENY
_hook_done=true
cat <<'DENY'
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "deny",
    "permissionDecisionReason": "BLOCKED: You are editing a file in the main checkout. You MUST set up a worktree before making any changes.\n\nTo set up your worktree:\n1. Run: ls .worktrees/ 2>/dev/null  (check which agent names are taken)\n2. Pick an unclaimed name from: rapi, anis, alice, marian, snow-white, blanc, elegg, trony\n3. Run: git worktree add .worktrees/<name> -b <name>/feat/<topic> main\n4. Run: ln -s ../../.venv .worktrees/<name>/.venv\n5. cd .worktrees/<name> and work from there\n\nSee CLAUDE.md 'Concurrent Work' section for full instructions."
  }
}
DENY
