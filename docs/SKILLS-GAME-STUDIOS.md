# Claude Code Game Studios skills in ember-and-fang

This project uses the skill pack from
[`Donchitos/Claude-Code-Game-Studios`](https://github.com/Donchitos/Claude-Code-Game-Studios),
vendored from `../HearthLight` at upstream commit
`abc0de79d6ceb0b5d7aa693945849b3937afbe6a` (v1.3.0).

The project already had the CCGS configuration and artifact tree
(`CLAUDE.md`, `project.yaml`, `design/`, `docs/architecture/`, `production/`).
The skill bodies and their `.claude/` support tree were missing, so they were
restored here.

## Installed layout

| Path | What it is |
|---|---|
| `.claude/skills/<name>/` | The 78 upstream skills, copied unmodified except for the `code-review` rename described below. |
| `.claude/agents/` | Upstream role prompts (reference only; not registered as Codex agents). |
| `.claude/docs/`, `.claude/rules/`, `.claude/scripts/`, `.claude/hooks/`, `.claude/engines/`, `.claude/genres/` | Upstream support tree that the skills call at runtime. |
| `.codex/skills/<name>` | Symlinks to `.claude/skills/<name>` so Codex discovers the same skill files. |
| `.codex/skills/studio-code-review/` | A real copy of the upstream `code-review` skill, renamed to avoid colliding with the OMX `$code-review` workflow. |
| `.codex/skills/game-studio/` | The Codex entry point and compatibility guide for this pack. |

`.claude/` remains local-only because this repository's `.gitignore` excludes
it. Codex follows the `.codex/skills` symlinks to the local copies.

`project.yaml` still records `framework.version: 1.2.0` while this pack is
v1.3.0. No skill reads that key, but bump the marker if you want the config to
match the installed skills.

## Invoking the skills in Codex

Codex skills are not slash commands. Use the skill name with `$`, or ask for it
in natural language:

```text
$brainstorm a new enemy for Ember and Fang
$balance-check scripts/balance
$quick-design add a support tower
$playtest-report turn these notes into a structured report
$studio-code-review scripts/core
```

The upstream instructions use Claude Code slash commands such as `/prototype`.
Read them as `$prototype` in Codex. When a skill calls another skill, use the
same name in Codex.

## Codex compatibility rules

The skill bodies are Claude-native. When following one in Codex:

1. Ignore Claude-only frontmatter: `argument-hint`, `allowed-tools`, `model`,
   `user-invocable`, `disable-model-invocation`.
2. Ignore a `!`-prefixed preamble line. Claude Code runs it before showing the
   skill; Codex must run the command itself. Replace
   `${CLAUDE_SKILL_DIR}` with `.claude/skills/<skill-name>` and
   `$CLAUDE_PROJECT_DIR` with the repository root, then run the command from the
   repository root.
3. Read `AskUserQuestion` as "ask the user one concise question" (or use the
   native question tool when the current Codex surface provides one). Do not
   invent an answer.
4. Read `Agent` / subagent steps as "use a Codex native subagent when delegation
   is warranted". Use an installed role such as `explore`, `executor`,
   `designer`, `researcher` or `test-engineer`; do not assume the upstream
   Claude agent roster exists.
5. Read `Read`, `Glob`, `Grep`, `Write`, `Edit` and `Bash` as the Codex
   equivalents. Keep commands running from the repository root.
6. The upstream pipeline writes to `design/`, `docs/architecture/`,
   `production/epics/`, `production/sprints/` and `production/qa/`. This project
   already has that layout, so those paths are valid here.
7. The upstream `code-review` skill is installed as `studio-code-review`. The
   OMX `$code-review` skill remains the default repository review workflow.

## Good first uses in ember-and-fang

| Skill | Use |
|---|---|
| `brainstorm` | New enemies, towers, rooms and modes grounded in the game brief and existing GDD. |
| `quick-design` | Small tuning or mechanic specs that should stay lightweight. |
| `balance-check` | Check combat, economy and progression curves in `scripts/` and data files. |
| `design-review` | Review `design/gdd/` or a feature brief for completeness and consistency. |
| `content-audit` | Compare GDD content counts with what is implemented. |
| `bug-report`, `bug-triage` | Structured bug capture and prioritisation. |
| `playtest-report` | Turn playtest notes into a structured report. |
| `perf-profile` | Profile Godot frame time, draw calls and pools. |
| `scope-check` | Catch scope creep against the current plan. |
| `estimate` | Estimate a change before committing to it. |
| `smoke-check`, `test-setup`, `test-helpers`, `test-flakiness`, `regression-suite`, `test-evidence-review` | Test and CI work against `tests/` and the Godot test runner. |
| `security-audit` | Save tampering, input validation and local-data exposure. |
| `asset-audit`, `asset-spec`, `art-bible`, `ux-review` | Art and UI audits against `design/art/`, assets and the UX specs. |
| `localize`, `patch-notes`, `write-changelog` | Shipping and player-facing text work. |
| `studio-code-review` | The studio's architectural review lens when requested. |

The story pipeline is already in use:

```text
design/game-brief.md -> $create-stories -> $dev-story <-> $story-done
```

Epic and story status lives under `production/epics/ember-fang/`.

## What was not installed

- `.claude/settings.json` was not copied, so upstream Claude Code hooks,
  permissions and status-line changes are not activated.
- The 49 upstream agent prompts in `.claude/agents/` are vendored for reference
  but are not converted into Codex agent TOMLs. OMX owns the Codex role catalog.
- Root template trees are not copied. This project already has its own
  `design/`, `production/` and `docs/` content.
- The upstream root `CLAUDE.md` is not installed at the repository root, so it
  cannot override this project's existing `CLAUDE.md`.

## Updating

The pinned source is `.claude/docs/game-studios-upstream-CLAUDE.md` plus the
support tree. To update from a newer upstream or HearthLight copy:

1. Copy `.claude/{skills,agents,docs,rules,scripts,hooks,engines,genres}`
   without overwriting `project.yaml` or this project's design content.
2. Re-create the `.codex/skills/<name>` symlinks (skip `code-review`) and keep
   `.codex/skills/studio-code-review` as the renamed copy.
3. Re-apply the Codex note at the top of `studio-code-review/SKILL.md` and the
   `name`/`description` change.
4. Update the commit hash in this file.

## Verification

```bash
# Codex discovers the symlinked skills
codex debug prompt-input | rg 'brainstorm|balance-check|studio-code-review'

# The studio config resolves for ember-and-fang
bash .claude/hooks/yaml-helper.sh resolve_config --keys engine_values,engine_row,commands

# Repo checks are unaffected
godot --headless --path . --script res://tests/test_runner.gd
```
