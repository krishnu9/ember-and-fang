# Story 001: Gradual berry heal and consumption cooldown

> **Epic**: Ember & Fang — v1.5 Refinement
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-10

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.5 scope", item 3
**Requirement**: Brief MVP feature 3 (gradual berry heal)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [ ] A berry restores half its heal pool immediately and the other half over 4 s. The pool stays `20 + Regrow × 10`, so an unmarked dog gets 10 now and 10 across the next 4 s.
- [ ] The instant share, the over-time share and the duration live in `data/difficulty.json` under a `heal` block; `dog.gd` hardcodes none of them.
- [ ] The over-time remainder is held on the Dog and applied in `Dog.update`; it stops when the pool is spent or HP reaches `effective_max_hp`, and never overshoots the pool.
- [ ] A second berry is refused while the remainder is still running, until the consumption cooldown (default 3.0 s, data-driven) elapses.
- [ ] A refused eat — no berries, already at full health, still on cooldown — consumes no berry, starts no remainder, and sends its existing message.
- [ ] Red Tooth lifesteal and the passive day regen of 0.9 hp/s are unchanged.
- [ ] The floating `+N` text and the berry particles fire once per accepted berry, on the instant share.
- [ ] `tests/unit/berry_heal_test.gd` asserts the split, the tick curve, 4 s completion, the cooldown refusal, the no-overshoot ceiling, and the unchanged Red Tooth and regen paths.

---

## Implementation Notes

- `healCd` already exists on `Dog` and is set to `0.5` in `eat_berry`; raise it to the data value rather than adding a second field.
- Track the remainder as a `heal_remaining` / `heal_rate` pair on `Dog`, ticked next to the regen block in `update`.
- Keep `eat_berry` the only entry point: marks and the balance harness both go through it.
- An in-flight remainder is not persisted; a save made mid-heal drops it. Saves are taken at dawn.

---

## Out of Scope

- New berry types, or changing berry yield, drop rates or the starting stock.
- Changing passive day regen or Red Tooth lifesteal.
- Persisting an in-flight heal remainder across save/load.

---

## Files

- `scripts/core/dog.gd` — `heal_remaining`/`heal_rate`, the overtime tick in `update`, `eat_berry` split and cooldown
- `scripts/core/game_data.gd` — `heal()` accessor, required-section and bounds validation
- `data/difficulty.json` — the `heal` block
- `scripts/autoload/debug.gd` — `--eat-berry` boot flag, for the evidence capture (deviates: added for verification)
- `tests/unit/berry_heal_test.gd` — 8 test functions, 33 checks
- `tests/test_runner.gd` — `_test_berry_heal()` wired, stale heal assertion updated
- `tests/unit/fang_marks_survival_test.gd` — two stale berry assertions updated (deviates: outside the original scope)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/berry_heal_test.gd` — split, curve, completion, cooldown refusal, ceiling, unchanged Red Tooth and regen.

---

## Dependencies

- Depends on: None
- Unlocks: `story-005-v1-5-sweep.md`

---

## Completion Notes

**Completed**: 2026-11-10
**Criteria**: 8/8 passing
**Deviations**: `tests/unit/fang_marks_survival_test.gd` and `scripts/autoload/debug.gd` changed outside the original file list — the first to fix assertions that hardcoded the old one-shot heal, the second to add a `--eat-berry` boot flag for the evidence capture.
**Test Evidence**: `tests/unit/berry_heal_test.gd` — suite green, 874 checks, 0 failures; screenshot `production/qa/evidence/story-001-gradual-berry-heal/01-berry-instant-share.png` shows `+10` and HP 61/95.
**Reviewed by**: self, no independent review
