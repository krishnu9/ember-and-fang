# Story 008: Balance sweep, regression and the v1.3 report

> **Epic**: Ember & Fang — v1.3 Fang Marks
> **Status**: Done
> **Layer**: Core
> **Type**: Config/Data
> **Estimate**: M
> **Manifest Version**: N/A (minimal tier)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.3 scope", item 7
**Requirement**: TR-FANG-008 (no TR registry at the minimal tier)

**ADR Governing Implementation**: N/A — minimal tier.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: LOW
**Engine Notes**: The harness is a `Node` scene run headlessly; it must stay deterministic and must not write a player save (`SaveGame.suspended`).

---

## Acceptance Criteria

- [x] The harness runs a no-mark control and a marks-enabled policy over 25 seeds × 3 cycles, and per-mark ablations over 10 seeds × 1 cycle.
- [x] No mark adds more than 15 points of survival on any night over the control.
- [x] No mark shifts Widow kill time by more than 25%.
- [x] `print_report` prints the control, the marks-enabled run and one row per mark, with the thresholds and a PASS/FAIL verdict.
- [x] The full automated suite is green and `production/qa/balance-v1.3.md` records the numbers and the verdict.
- [x] Any mark outside a threshold is tuned in `data/fang_marks.json` and re-run, not waived in the report.

---

## Implementation Notes

- "Survival points" = nights survived summed across the suite, the same unit the existing report uses.
- Ablations run with only the mark under test available; the control has none.
- Keep the harness fast enough to run inside the normal suite (the 10×1 staging exists for that reason).

---

## Out of Scope

- External playtests (a later `/playtest-report`).
- v1.4 marks.

---

## Files

- `tests/balance_sim.gd`
- `tests/balance_sim_test.gd`
- `production/qa/balance-v1.3.md`

---

## QA Test Cases

N/A — the report's own PASS/FAIL rows are the test.

---

## Test Evidence

**Story Type**: Config/Data
**Required evidence**: a smoke-check pass and `production/qa/balance-v1.3.md`.
**Status**: [x] Created — `production/qa/balance-v1.3.md`. The sweep ran 25 seeds × 3 cycles for control and marks-enabled, and 10 seeds × 1 cycle for all 12 ablations; every mark is inside the 15-point survival and 25% Widow-time bounds (verdict PASS). Full suite: 649 checks, 0 failures.

---

## Dependencies

- Depends on: `story-003`, `story-004`, `story-005`, `story-006`, `story-007`
- Unlocks: None
