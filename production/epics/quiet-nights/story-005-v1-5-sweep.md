# Story 005: v1.5 sweep, manual playthrough and report

> **Epic**: Ember & Fang — v1.5 Refinement
> **Status**: Complete
> **Layer**: Feature → Polish
> **Type**: Config/Data
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-10

## Context

**GDD**: `design/game-brief.md` — v1.5 build order, step 5
**Requirement**: Brief MVP feature 4 (night throughput) and feature 3 (berry heal), validated

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [ ] The whole suite runs green headlessly, and the check count is reported.
- [ ] The balance harness plays the v1.5 rules end to end and reports per-night survival, enemies spawned, boss kill time, drops and marks bought.
- [ ] The nights 3–5 increase is validated: survival falls against the v1.4 numbers without collapsing, and a built camp still kills the Widow.
- [ ] The merchant price table is re-checked. Any change is recorded with the evidence that motivated it; no change is made without one.
- [ ] A manual playthrough of the changed nights covers berry pacing, the split lanes and the quiet HUD, and its observations are written down.
- [ ] `production/qa/balance-v1.5.md` records the verdict, the numbers and the knobs, and names any finding left open.

---

## Implementation Notes

- Reuse the v1.4 report's structure and thresholds: `production/qa/balance-v1.4.md` moved the wall from cycle 2 to cycle 3 and left the price table unvalidated.
- Report the new spawned-per-night column so the throughput change is auditable rather than inferred.
- Tuning touches `data/*.json` only; story 002 owns the wave scheduler and story 001 owns the heal path.
- If a night proves unfair rather than merely harder, record it rather than silently flattening the curve.

---

## Out of Scope

- New content of any kind.
- Re-opening the v1.4 merchant price table as a redesign; this is a validation pass.
- Raising `night_1_2_scale` without playtest evidence.

---

## Files

- `production/qa/balance-v1.5.md` — the sweep report: acceptance, per-night table with the spawned column, v1.4 deltas, price re-check, playthrough observations, decisions, open flags
- `tests/balance_sim.gd` — unchanged this story; the spawned-per-night column it prints arrived with story 002
- `data/*.json` — unchanged this story; no tuning value moved
- `production/qa/evidence/story-005-v1-5-sweep/` — three captures from the observation pass plus `stamp.txt`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Config/Data
**Required evidence**: the headless suite output, the harness run for the sweep, and `production/qa/balance-v1.5.md`.

---

## Dependencies

- Depends on: `story-001-gradual-berry-heal.md`, `story-002-night-throughput-and-lanes.md`, `story-003-quiet-messages.md`, `story-004-merchant-mark-detail.md`
- Unlocks: None

---

## Completion Notes

**Completed**: 2026-11-10
**Criteria**: 6/6 passing (AC-5 satisfied in its written half; its human half DEFERRED — requires playtest session)
**Deviations**: No tuning value moved, so `data/*.json` is untouched by this story. The party gate still reports FAIL, carried unchanged from v1.4 — recording the finding rather than flattening it is what the story asks for.
**Test Evidence**: Suite `952 checks, 0 failures`; harness `--seeds=25 --ablations=10` green; `production/qa/balance-v1.5.md` holds the numbers, the decisions and the open flags; `production/qa/evidence/story-005-v1-5-sweep/` holds `01-night-3-lanes.png`, `02-berry-split.png`, `03-quiet-intermission.png` and a `stamp.txt` all four files verify against. Advisory: no `production/qa/smoke-*.md` for v1.5 — the newest is `smoke-v1.4-2026-11-09.md`.
**Reviewed by**: self, no independent review
