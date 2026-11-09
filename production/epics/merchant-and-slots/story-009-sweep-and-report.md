# Story 009: Full sweep, regression and v1.4 report

> **Epic**: Ember & Fang — v1.4 Merchant and Free Slots
> **Status**: Complete
> **Layer**: Feature → Polish
> **Type**: Config/Data
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — v1.4 build order, step 9
**Requirement**: Brief MVP feature 4 (drop tuning) and feature 5 (mark prices), validated

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [x] The whole suite runs green headlessly; the check count and any exit-time warning are reported. — `./run.sh --headless res://tests/test_runner.tscn` → **840 checks, 0 failures**; exit warnings `4 ObjectDB` on a plain launch / `227` under the suite, diagnosed in `production/qa/smoke-v1.4-2026-11-09.md`.
- [x] The balance harness places pads by coordinate, buys at most one mark per day in the active policy, buys nothing in the passive policy, and still honours `marks_enabled = false` and the `only_mark` ablations. — `tests/balance_sim.gd` (`_ensure_pads` → `_nearest_spot`, `_buy_mark`); asserted in `tests/balance_sim_test.gd` ("every night is played on placed pads", "the active policy buys at most one mark a day", "the passive policy buys no marks", "marks disabled buys nothing").
- [x] A harness run that places zero pads is reported as a harness bug, not a balance result. — `tests/balance_sim.gd:_pad_line`; asserted in `tests/balance_sim_test.gd` ("a run that places no pad is a harness bug").
- [x] The sweep reports survival, boss kill time, drops earned, patches per night, marks bought and pads placed. — `production/qa/balance-v1.4.md` (all six columns plus the per-night party table).
- [x] No mark adds more than 15 survival points on any night; no mark shifts Widow kill time by more than 25%. — all 12 ablations at +0.0 points; worst Widow shift Widow's Brood +4.6%. Per-mark gate PASS in `balance-v1.4.md`; the party arm's separate breach is recorded as a finding.
- [x] `production/qa/balance-v1.4.md` records the verdict and the repair/mark-price knobs, and `design/balance/` gets its check. — `production/qa/balance-v1.4.md`; `design/balance/balance-check-economy-2026-11-09.md` (CONCERNS).

---

## Implementation Notes

- The harness currently builds by pad index and resolves a draft; both silently stop working after v1.4 unless rewritten.
- Reuse the v1.3 report's thresholds and structure; report the new economy metrics alongside them.

---

## Out of Scope

- Retuning beyond what the sweep shows is necessary.
- CI setup.

---

## Files

tests/balance_sim.gd
tests/balance_sim_test.gd
production/qa/balance-v1.4.md
design/balance/balance-check-economy-2026-11-09.md

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Config/Data
**Required evidence**: full suite green plus `production/qa/balance-v1.4.md` with the sweep numbers.
**Status**: [x] Created — 840 checks / 0 failures; sweep recorded in `production/qa/balance-v1.4.md`; milestone report `production/qa/smoke-v1.4-2026-11-09.md`

---

## Dependencies

- Depends on: 002, 003, 004, 005, 006, 007, 008
- Unlocks: none — closes the milestone
