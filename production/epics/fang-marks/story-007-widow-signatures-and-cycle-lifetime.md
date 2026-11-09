# Story 007: Widow signatures and cycle lifetime

> **Epic**: Ember & Fang — v1.3 Fang Marks
> **Status**: Done
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal tier)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.3 scope", item 3
**Requirement**: TR-FANG-007 (no TR registry at the minimal tier)

**ADR Governing Implementation**: N/A — minimal tier.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: MEDIUM
**Engine Notes**: Boss death is handled in `Enemies.kill`; the draft offers are generated in `Game`. The signature must enter the offer pool for the same night's draft, which runs after the kill.

---

## Acceptance Criteria

- [x] Marks reset when a cycle completes; the three Widow signatures are the only marks that carry across the rollover.
- [x] On a cycle's first Widow kill, an unowned signature is forced into that night's three offers.
- [x] `widow_claimed_cycle` is set on the kill, stored in the checkpoint, and restored by a rewind so the night can be replayed and the trophy re-earned.
- [x] A signature already owned is never offered again; with all three owned, the offers fall back to the ordinary pool.
- [x] Each signature has a distinct effect: Widow's Kiss (bite venom), Widow's Veil (dash web), Widow's Brood (healing morsels on kills).
- [x] Unit tests cover carry-over, the forced offer, the rewind and the all-owned fallback.

---

## Implementation Notes

- Reset marks in `_begin_new_cycle` **after** deriving the carry-over set, and capture the checkpoint after the reset.
- On the kill, refresh `checkpoint["marks"]` and `checkpoint["widow_claimed_cycle"]` only when a checkpoint exists.
- The signature is one of the three offers, not a fourth card.

---

## Out of Scope

- Enemy resistances and counter-enemies.

---

## Files

- `scripts/core/game.gd`
- `scripts/core/enemies.gd`
- `scripts/core/fang_marks.gd`
- `tests/unit/widow_marks_test.gd`

---

## QA Test Cases

N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/widow_marks_test.gd`, run by the headless suite.
**Status**: [x] Created — `tests/unit/widow_marks_test.gd`, 20 checks covering carry-over, the forced offer, kill-and-claim, the all-owned fallback, rewind restore, Kiss venom, Veil snare and Brood healing. Full suite: 643 checks, 0 failures.

---

## Dependencies

- Depends on: `story-002`, `story-004`, `story-005`
- Unlocks: `story-008`
