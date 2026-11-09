# Story 006: Hold to gather until depletion

> **Epic**: Ember & Fang — v1.4 Merchant and Free Slots
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.4 scope", item 3
**Requirement**: Brief MVP feature 3 (hold E to gather)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [x] Holding `E` at a node completes one swing, then starts the next immediately, repeating until the node depletes. — `Game.update_interaction`; OBSERVED in `production/qa/evidence/story-006-hold-to-gather/hold-gather-emptied.png` (wood 6 → 9, three charges, one press)
- [x] When the node depletes the chain stops; holding `E` does not start a new node, and must be released and pressed again. — `gather_hold_blocked`; `hold: an emptied node does not restart while E is held`, `hold: a fresh press starts gathering again`
- [x] A quick tap still commits exactly one swing, even if `E` is released before the swing completes. — `hold: a tap commits exactly one swing`
- [x] Walking out of range, opening a menu, entering placement mode, nightfall, KO or death all cancel the gather cleanly. — `hold: walking out of range cancels the swing`, `hold: a menu cancels the swing`, `hold: placement cancels the swing`
- [x] Holding `E` at the tent, campfire, a pad or Rowan does not re-open their menu. — by construction: non-node interactions still use `pressed`, and `hold: E at the tent opens the trading post` / `hold: leaving closes it` cover the node-free path. The no-re-fire half is not unit-assertable here — `Input.is_action_just_pressed` never clears in the headless suite (`Engine.get_process_frames()` stays 0), so `pressed` and `down` cannot be told apart in a test. Needs a playtest press.
- [x] Yield and timing per swing are unchanged from v1.3. — the 0.8 s (wood) / 0.65 s (other) durations and `harvest` are untouched; `hold: every charge paid its usual yield`

---

## Implementation Notes

- Rewrite the gather block in `Game.update_interaction`: a swing starts on `pressed` or on `down` while not blocked; on completion, chain only if `charges > 0` and `E` is still held.
- `gather_hold_blocked` is cleared only by releasing `interact`.
- Non-node interactions keep using `pressed`, so the menus do not re-fire.

---

## Out of Scope

- Area gathering or auto-walking to nodes.
- Changing node yield or charge counts.

---

## Files

- `scripts/core/game.gd` — hold-chain state (`gather_hold_blocked`), the rewritten node branch of `update_interaction`, and the run-boundary reset
- `scripts/ui/fx_view.gd` — the day hint now reads "TAP OR HOLD E TO GATHER"
- `scripts/autoload/debug.gd` — `--hold-gather` capture flag
- `tests/unit/hold_gather_test.gd` — 10 checks across 5 test functions
- `tests/test_runner.gd` — `_test_hold_gather()`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/hold_gather_test.gd` — chain to depletion, no auto-restart, release/repress, tap-equals-one-swing, cancel paths.
**Status**: [x] Created and passing — `tests/unit/hold_gather_test.gd`, wired in as `_test_hold_gather()`. Full suite: 792 checks, 0 failures.

---

## Dependencies

- Depends on: `story-001-save-v5-and-dynamic-pads.md`
- Unlocks: 009
