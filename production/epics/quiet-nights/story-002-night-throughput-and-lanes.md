# Story 002: Night throughput and lane split

> **Epic**: Ember & Fang — v1.5 Refinement
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-10

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.5 scope", item 4
**Requirement**: Brief MVP feature 4 (night throughput and lanes)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [ ] `data/waves.json` can name a second gate set per wave that applies from a given night (`gates_late` with `min_night`); `WaveRunner` picks the set for the night being played.
- [ ] From night 3, waves 1 and 2 draw spawns from at least three gates, so one kill zone no longer covers every lane.
- [ ] Nights 3, 4 and 5 spawn more enemies in total than v1.4's 33 / 39 / 43; the increase lives in `data/waves.json`, not in `waves.gd`.
- [ ] Nights 1 and 2 keep their v1.4 counts by default, and a `waves.night_1_2_scale` value (default 1.0) in `data/difficulty.json` scales them without touching the night 3+ tables.
- [ ] The Widow is unchanged: same night, same HP and damage scaling, same enrage and summon thresholds, no new behaviour.
- [ ] Spawn intervals in `data/waves.json` are unchanged — spacing is deliberately not tightened, because two Ember Braziers are splash towers and clumping rewards them.
- [ ] The three-wave structure and the wave atmosphere lines are unchanged.
- [ ] `tests/unit/waves_test.gd` asserts the night-3 total rise, the late gate selection, night 1/2 parity at scale 1.0, and one Widow on night 5.
- [ ] The balance harness reports enemies spawned per night, so the increase is visible in the sweep.

---

## Implementation Notes

- `WaveRunner.build_waves` currently copies a wave's `gates` array straight through; resolve the gate set there, from the night, so `start_wave` keeps reading one array.
- Current sets are wave 1 `[0,2]`, wave 2 `[1,3]`, wave 3 `[0,1,2,3]`. The late sets must add a gate without removing the early ones, or the night-3 change becomes a lateral move.
- `_group_count` already expresses count growth; prefer raising `base` / `per_night` there over adding a new formula code path.
- Keep `night_1_2_scale` out of the boss group: it scales the nights' ordinary waves only.

---

## Out of Scope

- New enemy types, or changing the Widow's phases.
- Tightening spawn spacing.
- Rewriting the wave scheduler's state machine.

---

## Files

- `data/waves.json` — `gates_late`/`min_night` per wave, two night-3+ crawler/runner groups
- `data/difficulty.json` — `waves.night_1_2_scale`
- `scripts/core/waves.gd` — gate-set resolution in `build_waves`, night 1-2 scaling, spawned counter
- `scripts/core/game_data.gd` — `waves_config()` accessor and validation (shared with story 001)
- `tests/unit/waves_test.gd` — 5 test functions, 39 checks
- `tests/test_runner.gd` — `_test_waves()` wired
- `tests/balance_sim.gd` — spawned-per-night column

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/waves_test.gd` — night-3 rise, late gates, night 1/2 parity, single Widow.

---

## Dependencies

- Depends on: None
- Unlocks: `story-005-v1-5-sweep.md`

---

## Completion Notes

**Completed**: 2026-11-10
**Criteria**: 9/9 passing
**Deviations**: `scripts/core/game_data.gd` gained `waves_config()` and its validation, outside the original file list. The story's v1.4 baseline (33 / 39 / 43) does not match this tree (32 / 39 / 47); the test holds night 5 to the larger reading, so the new 34 / 43 / 53 clears it.
**Test Evidence**: `tests/unit/waves_test.gd` — suite green, 913 checks, 0 failures; `balance_sim --seeds=2` reports 15 / 23 / 34 / 43 / 53 spawned per night. Screenshot `production/qa/evidence/story-002-night-throughput-and-lanes/01-night-3-three-lanes.png`.
**Reviewed by**: self, no independent review
