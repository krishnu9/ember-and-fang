# Story 004: Bite family effects

> **Epic**: Ember & Fang — v1.3 Fang Marks
> **Status**: Done
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal tier)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.3 scope", item 4
**Requirement**: TR-FANG-004 (no TR registry at the minimal tier)

**ADR Governing Implementation**: N/A — minimal tier.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: LOW
**Engine Notes**: Enemy burn timers already exist for the brazier tower. Their tick goes through `damage()`, whose 1-damage floor turns a 4 dps burn into ~60 dps at 60 fps; the fix belongs here because the mark uses the same fields.

---

## Acceptance Criteria

- [x] Cinder Fang sets a burning state on every bitten enemy; its damage over time is applied per second, not per frame, and stacks multiply the rate.
- [x] Wide Fang widens the bite's reach and arc; it never adds flat damage.
- [x] Red Tooth heals the dog for a share of the damage the bite actually dealt.
- [x] Each effect has a distinct colour/particle/sound signature the player can attribute to the mark.
- [x] Burn kills count as kills and trigger the boss/splitter paths exactly once.
- [x] Unit tests cover the burn rate, the cleave reach, the lifesteal amount and stacking caps.

---

## Implementation Notes

- Compute the bite's reach and arc once from the mark stacks; do not special-case a test value.
- Lifesteal uses the returned dealt damage, so armour and the 1-damage floor are already applied.
- Burn refresh takes the stronger rate and the longer remaining time.

---

## Out of Scope

- Bark marks (v1.4).
- Dash and survival families (story 005).

---

## Files

- `scripts/core/dog.gd`
- `scripts/core/enemies.gd`
- `tests/unit/fang_marks_bite_test.gd`

---

## QA Test Cases

N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/fang_marks_bite_test.gd` run by the headless suite.
**Status**: [x] Created — `./run.sh --headless res://tests/test_runner.tscn`: 577 checks, 0 failures. `tests/unit/fang_marks_bite_test.gd` covers burn rate, refresh, reach, arc, lifesteal, caps and burn kills. The burn-rate check was confirmed failing against the pre-fix `damage()` tick.

---

## Dependencies

- Depends on: `story-001`, `story-003`
- Unlocks: `story-008`
