# Story 001: Save v5, dynamic pads and merchant state

> **Epic**: Ember & Fang — v1.4 Merchant and Free Slots
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.4 scope", items 1 and 6
**Requirement**: Brief MVP feature 1 (free slot placement) and feature 6 (no forced draft, save v5)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [x] `SaveGame.VERSION` is 5; a v1/v2 save migrates to 3, a v3 save to 4, a v4 save to 5 — no step is skipped. — `save_game.gd:_migrate`; `save_v5_migration_test.gd`
- [x] `_migrate_v3` stamps 4, not `VERSION`, so a v3 save cannot jump straight to 5. — `save_game.gd:_migrate_v3`; `save_v5_migration_test.gd`
- [x] Save v5 stores towers by `x`/`y`; `_migrate_v4` maps `{"pad": i}` through `WorldLayout.PADS`, drops out-of-range pads with a warning, and removes `draft_pending`, `draft_offers`, `draft_rerolled` and `drafted_days`. — `save_game.gd:_migrate_v4`; `save_v5_migration_test.gd`
- [x] `GameWorld.create` starts with `world.pads` empty and fills `world.build_spots`; no pad is created until a tower is built. — `world.gd:create`; `test_runner.gd` pads/build-spots assertions
- [x] Save v5 stores `merchant` (`offers`, `offers_day`, `offers_cycle`, `purchased_days`) and Rowan's `target` plus `target_node`; both restore. — `save_game.gd:save_run`, `game.gd:restore_run`; `content_save_test.gd`, `save_v5_migration_test.gd`
- [x] `restore_checkpoint` clears pads instead of nulling their towers, and keeps `merchant_purchased_days`. — `game.gd:restore_checkpoint`; `merchant_flow_test.gd:_test_rewind_keeps_the_purchase`
- [x] A migrated mid-draft v4 save resumes in the day phase with no draft. — `save_v5_migration_test.gd`
- [x] An unknown version above 5 is still refused. — `save_v5_migration_test.gd:_test_unknown_version`

---

## Implementation Notes

- Pad indices are gone after this story. `WorldLayout.PADS` survives only as the v4 mapping table and as deterministic build anchors.
- `merchant_purchased_days` is deliberately **not** in the checkpoint: a replayed day must not grant a second purchase, while marks already bought are kept.
- JSON numbers restore as floats — normalise `purchased_days`, `target_node` and tower coordinates.
- `restore_run` must fail loudly on a tower with neither `x`/`y` nor a valid `pad`, not index an empty pad array.

---

## Out of Scope

- Story 002: placement UI and markers.
- Story 003: the merchant screen that fills this state.

---

## Files

`scripts/autoload/save_game.gd` — VERSION 5, coordinate towers, merchant/Rowan persistence, migration chain fix and `_migrate_v4`
`scripts/core/world_layout.gd` — buildable-ground rules and `buildable_spots`
`scripts/core/world.gd` — pads start empty, `build_spots` added
`scripts/core/rowan.gd` — persisted `target_node`, optional third `assign` argument
`scripts/core/game.gd` — merchant state fields, checkpoint/cycle pad clearing, coordinate restore
`tests/unit/save_v5_migration_test.gd` — renamed from `save_v4_migration_test.gd`, v3→v5 and v4→v5 coverage
`tests/unit/save_v3_migration_test.gd`
`tests/unit/content_schema_test.gd`
`tests/unit/cycle_loop_test.gd`
`tests/unit/slot_budget_test.gd`
`tests/unit/feedback_fixes_test.gd`
`tests/unit/interaction_rules_test.gd`
`tests/integration/content_save_test.gd`
`tests/integration/playthrough_test.gd`
`tests/balance_sim.gd` — `_ensure_pads` anchors the harness on `WorldLayout.PADS`
`tests/test_runner.gd` — pads-empty/build-spots assertions, v5 test path

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `tests/unit/save_v5_migration_test.gd` run headlessly (v2/v3/v4 fixtures → v5, v5 round-trip), plus the existing suite staying green.
**Status**: [x] Created — `tests/unit/save_v5_migration_test.gd` plus the existing suite staying green (745 checks, 0 failures). Launch capture: `production/qa/evidence/story-001-save-v5-dynamic-pads/launch.png`

---

## Dependencies

- Depends on: none
- Unlocks: 002, 003, 004, 005
