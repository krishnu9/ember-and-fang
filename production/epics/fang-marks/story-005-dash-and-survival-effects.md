# Story 005: Dash and survival family effects

> **Epic**: Ember & Fang — v1.3 Fang Marks
> **Status**: Done
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal tier)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.3 scope", item 4
**Requirement**: TR-FANG-005 (no TR registry at the minimal tier)

**ADR Governing Implementation**: N/A — minimal tier.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: MEDIUM
**Engine Notes**: Enemy slow state already exists (`slowTimer`/`slowMul`) and is consumed by the movement code; reuse it for the dash web rather than adding a second slow path.

---

## Acceptance Criteria

- [x] Thorncoat reflects damage to the attacker when the dog is hurt; the attacker is the enemy passed through `Dog.hurt`.
- [x] Echo Step deals a second, delayed strike along the dash path, once per dash.
- [x] Silk-Sever cuts the Widow's web short and makes a dash clear an active web.
- [x] Guard reduces incoming damage while the dog has stood still briefly.
- [x] Regrow increases berry healing and daytime regeneration.
- [x] Scavenge pulls pickups toward the dog and shortens the collection radius.
- [x] Nobody adds flat bite damage; every mark changes timing, targeting or a resource.
- [x] Unit tests cover each effect's numeric contract and the no-flat-damage rule.

---

## Implementation Notes

- Delay queues (echo) live on `Game` and are ticked in its update, so they survive any call order.
- Guard needs a `stillTime` on the dog, reset the moment it moves or dashes.
- Scavenge must not change berry yield, only where and when it is collected.

---

## Out of Scope

- Widow signature marks (story 007).

---

## Files

- `scripts/core/dog.gd`
- `scripts/core/game.gd`
- `scripts/core/enemies.gd`
- `tests/unit/fang_marks_dash_test.gd`
- `tests/unit/fang_marks_survival_test.gd`

---

## QA Test Cases

N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: the two unit files above, run by the headless suite.
**Status**: [x] Created — `./run.sh --headless res://tests/test_runner.tscn`: 617 checks, 0 failures. `fang_marks_dash_test.gd` and `fang_marks_survival_test.gd` cover each numeric contract and the no-flat-damage rule across all nine family marks.

---

## Dependencies

- Depends on: `story-001`, `story-003`
- Unlocks: `story-008`
