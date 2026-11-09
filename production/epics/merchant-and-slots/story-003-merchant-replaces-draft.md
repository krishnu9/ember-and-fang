# Story 003: Merchant replaces the draft

> **Epic**: Ember & Fang — v1.4 Merchant and Free Slots
> **Status**: Complete
> **Layer**: Feature → Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.4 scope", items 5 and 6
**Requirement**: Brief MVP feature 5 (tent merchant) and feature 6 (no forced draft)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [x] No draft exists: `draft_*` state, `open_draft`/`resolve_draft`/`reroll_draft`/`handle_draft_input`, the draft UI, the save fields and the `--draft` flag are gone; dawn never pauses for a modal. — OBSERVED in `evidence/story-003-merchant-replaces-draft/dawn-no-draft.png`; no `draft` reference survives in `scripts/` or `tests/`.
- [x] The tent opens `CAMP UPGRADES`, `FANG MARKS`, `TRADE` and `LEAVE`; each submenu has a back row and the existing flat menu renderer draws all of it. — `merchant_flow_test.gd:_test_root_menu`; OBSERVED in `merchant-root.png`, `merchant-camp-upgrades.png`, `merchant-marks.png`, `merchant-trades.png`
- [x] Three seeded mark offers are shown per day, never Widow signatures, persisted in the save and re-rolled when the day or cycle changes. — `merchant_flow_test.gd:_test_marks_menu`, `_test_offers_are_seeded`
- [x] At most one mark may be bought per day; a second attempt is refused, and a replayed day after a checkpoint rewind is still refused. — `merchant_flow_test.gd:_test_purchase_lock`, `_test_rewind_keeps_the_purchase`
- [x] Marks cost berries/herbs only, priced from `data/merchant.json`; an unaffordable purchase is refused; a purchase applies the mark, syncs checkpoint marks and saves. — `game.gd:buy_mark`; `merchant_flow_test.gd:_test_purchase_lock`; OBSERVED in `merchant-purchase.png`
- [x] Trades exchange fixed resources both ways and are repeatable. — `game.gd:do_trade`; `merchant_flow_test.gd:_test_trades`
- [x] `marks_enabled = false` shows no offers and no mark rows. — `merchant_flow_test.gd:_test_marks_disabled`

---

## Implementation Notes

- `data/merchant.json` is validated by `GameData`: `offer_count == 3`, `max_purchases_per_day == 1`, every non-Widow mark in `data/fang_marks.json` has a price, and no price uses wood or stone.
- Offers are persisted, not re-derived: `FangMarks.offers` depends on the held marks, so a purchase would otherwise reshuffle the row.
- `merchant_purchased_days` resets in `_begin_new_cycle` but not on a checkpoint restore.
- Do not flatten the three sections into one menu — `menu_layout` caps at about six rows.
- Remove every `draft_*` reference across `game.gd`, `save_game.gd`, `fx_view.gd`, `debug.gd`, the harness and the tests; one survivor is a runtime error.

---

## Out of Scope

- Story 004: how the Widow's signature is granted.
- Mark removal, respec or selling; a second NPC; tabbed UI.

---

## Files

- `scripts/core/game.gd` — merchant API (`ensure_merchant_offers`, `mark_price`, `mark_purchase_available`, `buy_mark`, `do_trade`), three-section menu, every draft artefact removed
- `scripts/core/fang_marks.gd` — `merchant_offers()` seeding
- `scripts/core/game_data.gd` — `merchant.json` loader, validator and accessor
- `scripts/autoload/save_game.gd` — v3 migration no longer writes draft fields
- `scripts/autoload/debug.gd` — `--draft` removed, `--buy-mark` and `--open-menu=merchant|marks|trades` added
- `scripts/ui/fx_view.gd` — draft renderer removed
- `data/merchant.json` — created: offer count, purchase cap, prices, trades
- `tests/unit/merchant_flow_test.gd` — created, 7 test functions
- `tests/unit/widow_marks_test.gd` — draft-dependent cases removed
- `tests/unit/draft_flow_test.gd` — deleted (previously removed with the draft)
- `tests/test_runner.gd`, `tests/balance_sim.gd` — merchant flow wired in, draft policy removed
- `tests/unit/save_v5_migration_test.gd`, `tests/integration/playthrough_test.gd` — draft assertions replaced
- `production/qa/evidence/story-003-merchant-replaces-draft/` — six screenshots and `stamp.txt`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: `tests/unit/merchant_flow_test.gd` for the purchase lock, payment and offer rollover, plus retained screenshots of the three merchant sections and a purchase.
**Status**: [x] Created — `tests/unit/merchant_flow_test.gd` (7 test functions); screenshots in `production/qa/evidence/story-003-merchant-replaces-draft/`: `merchant-root.png`, `merchant-camp-upgrades.png`, `merchant-marks.png`, `merchant-trades.png`, `merchant-purchase.png`, `dawn-no-draft.png`

---

## Dependencies

- Depends on: `story-001-save-v5-and-dynamic-pads.md`, `story-002-buildable-ground-and-placement.md`
- Unlocks: 004, 009
