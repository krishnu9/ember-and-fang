# Story 004: Widow's signature granted free

> **Epic**: Ember & Fang — v1.4 Merchant and Free Slots
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.4 scope", item 6
**Requirement**: Brief MVP feature 6 (no forced draft; signature granted free)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [x] On a cycle's first Widow kill, an unowned, non-maxed Widow signature is applied immediately and for free, and `widow_claimed_cycle` is set. — `game.gd:claim_widow_signature`; `widow_marks_test.gd:_test_kill_claims`; OBSERVED in `evidence/story-004-widow-signature-free/widow-gift.png`
- [x] The granted mark is written into the cycle checkpoint and survives a tent-loss rewind. — `widow_marks_test.gd:_test_kill_claims`, `_test_rewind_keeps_the_claim`
- [x] If every signature is already held, the kill claims the cycle without granting a duplicate and without error. — `widow_marks_test.gd:_test_all_owned_claims_nothing`
- [x] A replayed cycle's Widow kill can re-earn the claim after a rewind. — `widow_marks_test.gd:_test_replayed_cycle_grants_again`
- [x] Merchant offers never contain a Widow signature, before or after a claim. — `widow_marks_test.gd:_test_merchant_never_sells_a_signature`
- [x] Signatures carry across a cycle rollover; other marks still reset. — `widow_marks_test.gd:_test_carry_over`

---

## Implementation Notes

- `FangMarks.offers` loses the forced-signature injection and the reroll seed mixing.
- New `signature_to_grant(marks, world_seed, cycle)` picks deterministically from sorted unowned signature ids and returns `""` when all are held.
- `claim_widow_signature` follows the merchant purchase path: apply, set the claim, `_sync_checkpoint_marks()`.

---

## Out of Scope

- Merchant UI (story 003).
- Any new marks.

---

## Files

- `scripts/core/fang_marks.gd` — `signature_to_grant()` added; the draft's `offers()`, `available_marks()` and no-mark sentinel removed
- `scripts/core/game.gd` — `claim_widow_signature()` grants the signature for free with a toast, a ring and a checkpoint sync
- `scripts/autoload/debug.gd` — `--widow-gift` capture flag
- `tests/unit/widow_marks_test.gd` — grant, all-owned, rewind and shelf cases
- `tests/unit/fang_marks_test.gd` — merchant pool rules and grant selector replace the draft offer cases
- `production/qa/evidence/story-004-widow-signature-free/` — `widow-gift.png`, `stamp.txt`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/widow_marks_test.gd` updated — claim, rewind, all-owned fallback, and offers never injecting a signature.
**Status**: [x] Created — `tests/unit/widow_marks_test.gd` (9 test functions, 4 of them new or extended) and `tests/unit/fang_marks_test.gd` (grant selector; draft generators removed). Screenshot: `production/qa/evidence/story-004-widow-signature-free/widow-gift.png`

---

## Dependencies

- Depends on: `story-003-merchant-replaces-draft.md`
- Unlocks: 009
