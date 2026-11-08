# Story 001: Balance harness and tuning

> **Epic**: Ember & Fang — v1.1
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: [set by /dev-story when implementation begins]

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 1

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

- [ ] A headless simulation runs at least 200 seeded nights with no window and exits non-zero if a run errors.
- [ ] The same seed produces the same result twice; the harness uses the real `Game`, `WaveRunner` and `Enemies` code rather than a copy of the rules.
- [ ] The harness reports per night: survival rate, average tent HP at dawn, resources at dawn, and the wave where failed runs died.
- [ ] A report is written to `production/qa/balance-v1.1.md` with a per-night table.
- [ ] The report flags any night-to-night survival drop of more than 25 percentage points.
- [ ] Each flagged curve (`1.16^n` HP, +5%/night damage, 1.25 speed cap, berry supply) is either confirmed or changed, with before/after numbers recorded.
- [ ] The existing headless parity suite still passes.

---

## Implementation Notes

- Add a small policy that plays a fixed, documented build order, so runs are comparable.
- Reuse `SaveGame`/RNG seeding so a seed fully determines a run.
- Keep the harness out of the shipped scene; it is a test-only entry point.

---

## Out of Scope

- Story 002: data tables and save format.
- Story 005: new content, which will be balanced after it exists.

---

## Files

- `tests/balance_sim.gd`
- `tests/balance_sim.tscn`
- `tests/balance_sim_test.gd`
- `production/qa/balance-v1.1.md`
- `scripts/core/enemy.gd` (removed double exponential boss scaling)
- `tests/test_runner.gd` (registers the balance self-check)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `tests/balance_sim_test.gd` — must exist and pass

**Status**: [x] Created and passing

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/ember-fang/story-002-content-data-tables-and-save.md`
