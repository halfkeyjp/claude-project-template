<!-- TEMPLATE INSTRUCTIONS — DELETE THIS SECTION AFTER INITIALIZATION -->

# Claude Project Template

A GitHub template for standing up new Python projects with built-in agent
workflow conventions for Claude Code.

## What's Included

- **CLAUDE.md** — Agent conventions: agent log, architecture doc updates, PR
  workflow, worktree isolation, memory hygiene
- **Worktree enforcement hook** — Blocks edits outside `.worktrees/` directories
- **PR architecture gate** — Blocks PRs when code changes without ARCHITECTURE.md updates
- **Python-first Makefile** — lint, test, format, pr-check targets
- **Init script** — Agent-friendly project initialization

## Usage

1. Click **"Use this template"** on GitHub to create your repo
2. Clone the new repo
3. Tell your agent: "Initialize this project as `<your-project-name>`"
4. The agent will run `./scripts/init.sh`, fill in the architecture doc, and commit

## What the Init Script Does

- Replaces `{{PROJECT_NAME}}` placeholders across the repo
- Optionally overrides the default agent name pool (`--agents "name1,name2,..."`)
- Removes itself after running

<!-- END TEMPLATE INSTRUCTIONS -->

---

# {{PROJECT_NAME}}

## Overview

*Describe what this project does.*

## Setup

```bash
python3 -m venv .venv
source .venv/bin/activate
make setup
```

## Development

```bash
make lint        # Check for lint issues
make test        # Run tests
make format      # Check formatting
make pr-check    # Verify ARCHITECTURE.md is updated
```

## Project Structure

```
├── docs/
│   ├── ARCHITECTURE.md    # System architecture (keep current)
│   ├── AGENT_LOG.md       # Agent change log
│   └── plans/             # Design and implementation plans
├── CLAUDE.md              # Agent conventions
└── Makefile               # Dev commands
```
