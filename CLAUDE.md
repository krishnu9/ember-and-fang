# Claude Code Game Studios -- Game Studio Agent Architecture

Indie game development managed through 49 coordinated Claude Code subagents.
Each agent owns a specific domain, enforcing separation of concerns and quality.

## Technology Stack

- **Engine**: Godot 4.7 (GL Compatibility renderer)
- **Language**: GDScript
- **Version Control**: Git with trunk-based development
- **Build System**: `run.sh` (uses vendored `tools/Godot.app`, falls back to `godot` on `PATH`)
- **Asset Pipeline**: Aseprite generators in `tools/aseprite/`, rebuilt with `./tools/aseprite/build.sh`
- **Sprite Candidate Pipeline**: `skills/spritecook-pixel-pipeline/` for Gemini or SpriteCook candidates, downstream cleanup, and Godot verification

> **Note**: Engine-specialist agents exist for Godot, Unity, and Unreal with
> dedicated sub-specialists. Use the set matching your engine.

## Project Structure

@.claude/docs/directory-structure.md

## Pixel Art Workflow

Use the project-local `skills/spritecook-pixel-pipeline/` skill for pixel-art
candidates and game-asset integration. It defaults to manual Gemini generation:
the helper writes short prompts, the user downloads candidates into
`art/incoming/`, and the helper handles magenta/sparkle removal,
nearest-neighbor sizing, comparison sheets, Aseprite handoff, and optional
install/backup/test steps.

```sh
SKILL="$PWD/skills/spritecook-pixel-pipeline"
"$SKILL/scripts/run.sh" start tower_bramble:3 --open
"$SKILL/scripts/run.sh" ingest --open
"$SKILL/scripts/run.sh" finish --pick a --source art/candidates/<batch>/a/cleaned.png
"$SKILL/scripts/run.sh" finish --pick a --source art/candidates/<batch>/a/cleaned.png --install --test
```

- Keep generated batches and staged assets under `art/`; do not use macOS
  `Downloads` as the intake folder.
- `finish --install` backs up an existing destination under `art/backups/`.
  Inspect the result before replacing shipped art.
- Aseprite’s trial build cannot save files. Use a licensed Aseprite or another
  pixel editor before claiming the cleanup stage is complete.
- Read `skills/spritecook-pixel-pipeline/SKILL.md` and
  `skills/spritecook-pixel-pipeline/references/ember-and-fang.md` for the full
  workflow, acceptance gates, and stop conditions.

## Engine Version Reference

<!-- ENGINE-REFERENCE-IMPORT: the line below is engine-specific. /setup-engine
     rewrites it to @docs/engine-reference/<engine>/VERSION.md for the chosen
     engine, so a Unity or Unreal project stops loading the Godot reference every
     session. It defaults to Godot (the template's example engine); skills that
     need the pinned version read docs/engine-reference/<engine>/VERSION.md on
     demand regardless of this import. -->
@docs/engine-reference/godot/VERSION.md


## Technical Preferences

`project.yaml` at the repo root is the primary config store — engine, specialists,
naming, platform, performance, modes. Skills resolve it via `resolve_config`
(see `.claude/docs/config-resolution.md`).

`.claude/docs/technical-preferences.md` is the **legacy fallback**, read on demand
when a key is absent from `project.yaml`. It is not imported here: before
`/setup-engine` runs it is almost entirely `[TO BE CONFIGURED]` placeholders, and
after it runs `project.yaml` holds the real values.

## Coordination Rules

@.claude/docs/coordination-rules.md

## Collaboration Protocol

**User-driven collaboration, not autonomous execution.**
Every task follows: **Question -> Options -> Decision -> Draft -> Approval**

- `modes.automation` (`project.local.yaml`, else `project.yaml`, else
  `collaborative`) decides when to ask before using Write/Edit tools:
  - `collaborative`: ask "May I write this to [filepath]?" before every write,
    with a draft or summary first; a multi-file change needs approval for the
    full changeset
  - `guided`: ask for major decisions and new files only. Edit existing files
    after a short summary, without waiting for a yes
  - `autonomous`: write without asking, except `automation_always_ask`
    categories, and log each decision
  - Always `collaborative`, with any agent they spawn: `/hotfix`, `/gate-check`,
    `/day-one-patch`, `/setup-engine`
  - Never needs an ask: `active.md` appends, agent memory, a subagent's new file
    at the path its orchestrating skill named (`.claude/rules/agent-memory.md`)
  - Major and minor are defined in `.claude/docs/automation-modes.md`
- No commits without user instruction
- A skipped or dismissed question is not an answer: act on nothing, re-ask in
  plain text and wait
- Started outside this file's folder? Warn first: hooks, deny rules and the
  ask-first mode load only when Claude Code starts here

See `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md` for full protocol and examples.

> **First session?** If the project has no engine configured and no game concept,
> run `/start` to begin the guided onboarding flow.

## Coding Standards

@.claude/docs/coding-standards.md

## Context Management

Read `.claude/docs/context-management.md` on demand — it is a reference, not
session context. Two of its conventions are load-bearing and cited by name
elsewhere in the repo, so they are restated here rather than lost:

- **`production/session-state/active.md` is the session checkpoint.** The file is
  the memory, not the conversation. Read it first after any compaction, crash, or
  `/clear`.
- **Helpers in `.claude/scripts/` emit observations, never verdicts.** A script
  that scores or judges will eventually contradict a mode or override it cannot
  see. (Cited by `artifact-check.sh` and `adr-dep-graph.sh`.)
