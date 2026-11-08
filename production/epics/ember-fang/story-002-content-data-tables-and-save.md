# Story 002: Content data tables and versioned mid-run save

> **Epic**: Ember & Fang — v1.1
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: [set by /dev-story when implementation begins]

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 2

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: NOT ASSESSED (no VERSION.md risk rating)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**:
- Required: N/A (minimal — no control manifest)
- Forbidden: N/A (minimal — no control manifest)
- Guardrail: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Enemy, tower and wave definitions load from data files instead of `const DEFS`, and the game behaves identically to v1.0.
- [ ] Changing a value in a data file changes the game without editing GDScript.
- [ ] Malformed data fails at load with a clear message naming the file and key, never a silent default.
- [ ] A save file carries a `version` field and round-trips day, phase, resources, upgrades, tower state and dog HP.
- [ ] A mid-run save can be resumed after quitting and relaunching the game.
- [ ] Saves are written atomically (temp file + rename), so a crash mid-write cannot corrupt the existing save.
- [ ] Loading a save from an unknown version either migrates it or refuses with a clear message; it never silently loads wrong state.
- [ ] The existing parity suite plus the new integration test pass.

---

## Implementation Notes

- Keep the data schema flat and readable; prefer JSON or Godot Resources over a custom parser.
- Validate on load, once, and cache the parsed tables.
- Migration path: a single `migrate(save)` function with a version switch, no per-field hacks.

---

## Out of Scope

- Story 001: balance decisions.
- Story 005: the new enemy and tower content.

---

## Files

- `scripts/core/game_data.gd` (new loader + validation)
- `scripts/core/enemy_data.gd`
- `scripts/core/tower_data.gd`
- `scripts/core/waves.gd`
- `scripts/core/game.gd` (world seed, resume)
- `scripts/autoload/save_game.gd`
- `data/enemies.json`
- `data/towers.json`
- `data/waves.json`
- `tests/integration/content_save_test.gd`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `tests/integration/content_save_test.gd` — must exist and pass

**Status**: [x] Created and passing

---

## Dependencies

- Depends on: `production/epics/ember-fang/story-001-balance-harness-and-tuning.md`
- Unlocks: `production/epics/ember-fang/story-003-sir-rowan-day-foreman.md`
