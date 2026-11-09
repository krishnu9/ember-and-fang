# Story 001: Fang Mark roster, data file and pure draft module

> **Epic**: Ember & Fang — v1.3 Fang Marks
> **Status**: Done
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal tier)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.3 scope", items 1 and 2
**Requirement**: TR-FANG-001 (no TR registry at the minimal tier)

**ADR Governing Implementation**: N/A — minimal tier has no ADRs; the brief and the decision log carry the rationale.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: LOW
**Engine Notes**: Plain GDScript data and RNG only. `RandomNumberGenerator.seed` is deterministic across runs; do not use the global `randi()`.

**Control Manifest Rules (this layer)**: N/A at minimal.

---

## Acceptance Criteria

- [ ] `data/fang_marks.json` holds 12 marks: nine family marks (Bite: Cinder Fang, Wide Fang, Red Tooth; Dash: Thorncoat, Echo Step, Silk-Sever; Survival: Guard, Regrow, Scavenge) and three Widow signatures.
- [ ] Every entry declares `id`, `name`, `family`, `verb`, `effect`, `stack` (`kind` + `max`) and `params`; there is no rarity field.
- [ ] The loader rejects duplicate ids, an unknown family, an unknown effect with no handler, and a stack max below 1, naming the file and key.
- [ ] A pure draft module returns three distinct offer ids for a given `(world_seed, cycle, day, reroll_count, owned, widow_claimed_cycle)`, and the same inputs always return the same offers.
- [ ] Stackable marks stay in the pool until their cap; unique marks leave the pool once taken; an exhausted pool returns the defined no-mark option.
- [ ] Unit tests cover offer determinism, stack exclusion, unique exclusion, widow gating and exhaustion.

---

## Implementation Notes

- The draft is pure: it reads a `marks` dictionary (id → stacks) and returns ids; it never touches `Game`, the filesystem or the scene tree.
- Seed the RNG from the four values combined with integer mixing, not from a string hash whose implementation may change.
- Sort the candidate ids before shuffling so the result does not depend on dictionary iteration order.
- The no-mark option is the empty string `""`, resolved as "take nothing still ends the dawn".

---

## Out of Scope

- Story 002: `Game` wiring, save schema and the dawn substate.

---

## Files

- `data/fang_marks.json`
- `scripts/core/fang_marks.gd`
- `tests/unit/fang_marks_test.gd`

---

## QA Test Cases

N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/fang_marks_test.gd`, run by the headless suite.
**Status**: [x] Created — `data/fang_marks.json`, `scripts/core/fang_marks.gd` and `tests/unit/fang_marks_test.gd` shipped in 93ef362; the suite covers roster shape, loader rejection and offer determinism.

---

## Dependencies

- Depends on: None
- Unlocks: `story-002`, `story-004`, `story-005`, `story-007`
