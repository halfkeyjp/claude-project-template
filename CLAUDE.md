# Project Instructions

## First-Time Setup — REQUIRED

If `docs/ARCHITECTURE.md` contains the placeholder `{{PROJECT_NAME}}`, this
project was created from the template but not yet initialized.

**Run:** `./scripts/init.sh <project-name>`

This replaces all placeholders and removes the init script. After running it:
1. Delete this "First-Time Setup" section from CLAUDE.md
2. Fill in `docs/ARCHITECTURE.md` with your project's actual architecture
3. Commit the initialization

## Agent Log — MANDATORY

**Every task that changes code MUST end with an entry in `docs/AGENT_LOG.md`.**

This is not optional. If you changed files, you document it. No exceptions.

**When:** As the final step of your work, before presenting options or claiming completion.

**Format:**

```markdown
## YYYY-MM-DD — Agent-Name — `branch-name` (PR #N if applicable)

**What changed:**
- [Bullet list of every meaningful change]

**Why:**
- [Motivation — what problem this solves]

**Gotchas:**
- [Anything surprising, fragile, or easy to miss]

**Follow-ups:**
- [Work deferred or discovered during this task]
```

**If you are a subagent:** Include the agent log entry in your report back to the controller. The controller is responsible for writing it to `docs/AGENT_LOG.md`.

**Red flags — you're about to skip this:**
- "I'll do it later" — No. Do it now.
- "This change is too small" — If you committed it, log it.
- "The controller will handle it" — Only if you told the controller what to write.

## Architecture Doc — MANDATORY

**Read `docs/ARCHITECTURE.md` before starting any task that modifies code or system behavior.** This is your onboarding document. It describes the current state of the system — components, data flow, schemas, deployment, and runbooks for common tasks. For docs-only or config-only changes where you already understand the context, you may skip this.

**Update `docs/ARCHITECTURE.md` before creating a PR.** If your changes affect the system's shape — new modules, changed interfaces, new DB tables, new services, updated deployment — update the relevant sections. The `make pr-check` target will block PR creation if you forget. Note: `make pr-check` only triggers on code file changes (`.py`, `.html`, `.js`, `.yaml`, `.yml`, `docker-compose*`, `nginx*`, `Makefile`). For docs-only PRs it will pass automatically.

**Keep it current-state only.** ARCHITECTURE.md describes what exists *now*, not what changed or why. That's what the Agent Log is for.

## PR Workflow

Every completed task must end with a PR. The workflow:

1. Work on a feature branch (`feat/`, `fix/`, etc.)
2. Update `docs/ARCHITECTURE.md` to reflect your changes
3. Add an entry to `docs/AGENT_LOG.md`
4. Run `make pr-check` — fix any failures
5. Run `make lint && make test`
6. Create the PR

**Only the controller agent creates PRs.** Subagents may commit and push to the feature branch, but never create PRs. Subagents report their work — including suggested ARCHITECTURE.md and AGENT_LOG.md updates — back to the controller.

## Git Workflow

This repo follows **trunk-based development**. When starting new work, verify it is being done in an appropriately named short-lived feature branch (e.g., `feat/description`, `fix/description`). Do not commit directly to `main`.

## Concurrent Work

Multiple agents may work on this repo simultaneously using git worktrees for
isolation. Each agent claims a unique identity and works in its own directory.

**When to use worktrees:** Always. Every agent uses the full worktree lifecycle
for every task, no exceptions. A `PreToolUse` hook in `.claude/settings.json`
blocks all file edits in the main checkout — you must be working from a
`.worktrees/<name>/` directory or your edits will be denied.

### Agent Name Pool

Names drawn from Goddess of Victory: NIKKE:

```
rapi, anis, alice, marian, snow-white, blanc, elegg, trony
```

A name is "claimed" when its worktree directory exists (`.worktrees/<name>/`).
On session start, pick randomly from unclaimed names. If all 8 are taken, report
to the user and ask them to clean up.

### Worktree Lifecycle

**1. Claim identity + create worktree:**

```bash
ls .worktrees/ 2>/dev/null          # check which names are taken
git worktree add .worktrees/<name> -b <name>/feat/<topic> main
ln -s ../../.venv .worktrees/<name>/.venv
cd .worktrees/<name>
```

**2. Scan for stale worktrees** (before claiming):

- Branch already merged to main → rescue untracked data files (see step 6), then auto-remove worktree + branch
- No commits ahead of main AND no uncommitted changes → rescue untracked data files, then auto-remove
- Has unmerged work → leave alone, pick a different name

**3. Work normally.** All existing conventions (CLAUDE.md, CONTRIBUTING.md,
ARCHITECTURE.md) apply inside the worktree.

**4. Create PR:**

```bash
make pr-check
make lint && make test
git push -u origin <name>/feat/<topic>
gh pr create --title "[<Name>] <description>" --body "..."
```

Report the PR URL to the user and wait for approval.

**5. Merge on user approval:**

```bash
git fetch origin main
git rebase origin/main
make lint && make test
gh pr merge <pr-number> --merge
```

If rebase conflicts can't be auto-resolved, tell the user and leave the PR open.
Max 3 rebase-retry attempts if main moves during merge.

**6. Cleanup:**

**IMPORTANT:** `git worktree remove` permanently deletes all untracked and
gitignored files in the worktree (data dumps, session files, etc.). Before
removing, copy any valuable untracked files to the main checkout. Also, never
run `git worktree remove` while your shell CWD is inside the worktree — it
will break all subsequent commands in the session.

```bash
# First: rescue any untracked/gitignored data files from the worktree
# (adjust globs for your project — e.g. *.jsonl, *.db, session files)
cp .worktrees/<name>/<valuable-files> . 2>/dev/null

# Then: remove from the main checkout directory (never from inside the worktree)
cd /path/to/project
git worktree remove --force .worktrees/<name>
git push origin --delete <name>/feat/<topic> 2>/dev/null
git branch -d <name>/feat/<topic> 2>/dev/null
```

### Branch Naming

Use `<name>/feat/<topic>` or `<name>/fix/<topic>` where `<name>` is your claimed
agent name. Example: `rapi/feat/add-caching`.

### PR Conventions

Title format: `[Name] description` — e.g. `[Rapi] Add query caching`.

### Python Venv

Symlink the main checkout's `.venv/` into your worktree (see step 1 above).
Do not create a separate venv. The relative symlink `../../.venv` works because
worktrees live at `.worktrees/<name>/`.

## Before Starting Any New Work

For tasks that modify code or system behavior, read `README.md` and `docs/ARCHITECTURE.md` first to understand the current state of the project, what has already been attempted, and what exists. This ensures you don't duplicate past efforts or revisit approaches that have already been tried. For docs-only or config-only fixes where you already understand the context, this can be skipped.

## Memory Hygiene

Agent memory persists across sessions. Stale memory causes incorrect assumptions and wasted work — treat it like code that needs maintenance.

**When to update memory:**
- After merging a PR that changes system behavior, paths, schemas, or conventions
- When you discover a fact in memory that contradicts reality (fix it immediately)
- At the end of a session that revealed new stable facts about the project

**Principles:**
- **Prune over accumulate.** Remove superseded facts rather than appending corrections.
- **Separate stable from volatile.** Schema column names rarely change; PIDs and row counts go stale fast. Label volatile state with dates so future agents know what to verify.
- **Don't duplicate CLAUDE.md.** If a convention is already here or in ARCHITECTURE.md, don't repeat it in memory. Memory is for facts discovered during work that aren't documented elsewhere.
- **Verify before writing.** Don't save conclusions from a single file read or incomplete investigation. Confirm against the actual system first.

**What NOT to store:**
- Session-specific context (current task, in-progress work)
- Facts already documented in CLAUDE.md or ARCHITECTURE.md
- Speculative conclusions from incomplete investigation

## Analysis Standards (Optional)

*Remove this section if your project doesn't involve data analysis.*

- **Never assume when data is available.** Every number in an analysis should come from actual data. If you find yourself picking a round number (e.g., "80% occupancy", "15% opex") without a source, stop — that's an assumption, not analysis.
- **Always label assumptions explicitly.** When you must make an assumption (because no data exists), call it out clearly. Mark it as an assumption, explain why you chose that value, and flag it as something that needs to be validated.
- **Separate facts from guesses.** In any analysis document, make it obvious which conclusions are backed by data and which rest on assumptions. Never let assumed inputs flow into conclusions that read as data-driven.
- **Frame unknowns as experiments.** When key variables are unknown, the analysis should recommend how to measure them — not pretend they're settled. The goal is to narrow the search space, not to produce false certainty.
