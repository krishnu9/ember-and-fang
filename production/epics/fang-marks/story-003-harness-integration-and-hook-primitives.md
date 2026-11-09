# Story 003: Harness integration and hook primitives

> **Epic**: Ember & Fang — v1.3 Fang Marks
> **Status**: Done
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal tier)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.3 scope", item 4 (hook primitives) and item 7 (control policy)
**Requirement**: TR-FANG-003 (no TR registry at the minimal tier)

**ADR Governing Implementation**: N/A — minimal tier.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: MEDIUM
**Engine Notes**: `Enemies.damage` currently returns `void`; changing the return type is source-compatible for callers that ignore it. `Dog.hurt` gains an optional attacker parameter after the existing ones so no call site changes.

---

## Acceptance Criteria

- [x] `Enemies.damage` returns the damage actually dealt (0 when the target was already dead).
- [x] `Dog.hurt` accepts the attacking enemy and passes it to the mark hooks.
- [x] `tests/balance_sim.gd` resolves pending drafts deterministically for the active and passive policies, and can run with marks disabled as a no-mark control.
- [x] The active and passive policies remain green and deterministic with marks enabled.
- [x] The long-run simulation test resolves drafts, so it still advances past dawn.

---

## Implementation Notes

- The harness must not invent a strategy per seed: one documented pick priority for active, index 0 for passive.
- `run_one(seed, policy, marks = true)` keeps the existing two-argument calls valid.
- The no-mark control is the baseline every mark ablation is measured against.

---

## Out of Scope

- Story 004/005: the effects themselves.

---

## Files

- `scripts/core/enemies.gd`
- `scripts/core/dog.gd`
- `scripts/core/game.gd`
- `tests/balance_sim.gd`
- `tests/test_runner.gd`

---

## QA Test Cases

N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: the existing headless suite green, including the balance self-check and the long run.
**Status**: [x] Created — `./run.sh --headless res://tests/test_runner.tscn`: 559 checks, 0 failures. `tests/unit/hook_primitives_test.gd` covers the damage return and the attacker hand-off; `tests/balance_sim_test.gd` covers the control and ablation runs.

---

## Dependencies

- Depends on: `story-001`, `story-002`
- Unlocks: `story-008`
