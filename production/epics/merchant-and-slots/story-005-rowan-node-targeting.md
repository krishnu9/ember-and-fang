# Story 005: Rowan gathers at a real node

> **Epic**: Ember & Fang — v1.4 Merchant and Free Slots
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.4 scope", item 2
**Requirement**: Brief MVP feature 2 (Rowan gathers at a node)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [x] The Gather order targets the nearest un-depleted wood or stone node to Rowan at assignment time, deterministically. — `game.gd:assign_rowan_order`, `nearest_node_index`; `rowan_orders_test.gd:_test_gather_targets_a_node`
- [x] He walks to that node and works it without consuming any `charges`; the payout equals the current Gather payout exactly. — `rowan_orders_test.gd:_test_gather_targets_a_node`; OBSERVED in `evidence/story-005-rowan-node-targeting/rowan-at-node.png`
- [x] If the node depletes while he is still walking, he re-targets the nearest remaining node; if it depletes while he works, the current cycle finishes first. — `game.gd:_update_rowan_work`; `rowan_orders_test.gd:_test_walking_retargets`, `_test_working_finishes_first`
- [x] With no matching node left, he falls back to the order's data point and still pays out. — `rowan_orders_test.gd:_test_no_node_falls_back`
- [x] The other three orders are unchanged. — existing fortify/scout/rest cases in `rowan_orders_test.gd` still pass
- [x] Save v5 restores his target and re-validates the node index. — `game.gd:restore_run`; `rowan_orders_test.gd:_test_save_round_trip`

---

## Implementation Notes

- `data/rowan_orders.json`'s Gather entry gains `"node_types": ["wood", "stone"]`; its `target` stays as the fallback.
- New `Game.assign_rowan_order` resolves the node and calls the unchanged `Rowan.assign(order, point)`, so Rowan stays decoupled from `World` and its existing unit tests still pass.
- Index tie-break keeps the choice deterministic.

---

## Out of Scope

- Lets Rowan harvest for the player (he does not).
- New orders.

---

## Files

- `scripts/core/game.gd` — `assign_rowan_order()`, `nearest_node_index()`, walking re-target in `_update_rowan_work`, node-index re-validation in `restore_run`
- `scripts/core/game_data.gd` — `node_types` validation for Rowan orders
- `scripts/core/rowan.gd` — unchanged API, now given the resolved node index
- `scripts/autoload/debug.gd` — `--rowan=` boots through `assign_rowan_order`
- `data/rowan_orders.json` — gather gains `node_types: [wood, stone]`
- `tests/unit/rowan_orders_test.gd` — 5 new test functions
- `production/qa/evidence/story-005-rowan-node-targeting/` — `rowan-walking.png`, `rowan-at-node.png`, `stamp.txt`

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/rowan_orders_test.gd` extended — nearest target, depleted skip, fallback, charges unchanged, save round-trip.
**Status**: [x] Created — `tests/unit/rowan_orders_test.gd` (5 new test functions). Screenshots: `production/qa/evidence/story-005-rowan-node-targeting/rowan-walking.png`, `rowan-at-node.png`

---

## Dependencies

- Depends on: `story-001-save-v5-and-dynamic-pads.md`
- Unlocks: 009
