# Story 007: Battle drops and the wood pickup

> **Epic**: Ember & Fang — v1.4 Merchant and Free Slots
> **Status**: Complete
> **Layer**: Core → Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.4 scope", item 4
**Requirement**: Brief MVP feature 4 (battle drops so repair is viable)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [x] Drop tables live in `data/enemies.json` as independent chance groups with weighted kinds; no drop chance is hardcoded in `Enemies.kill`. — `Enemies._drop_loot` / `_pick_kind`; `drops: the 16% berry/herb roll is data`, `drops: the 12% wood roll is data`
- [x] Normal enemies keep their 16% berry/herb roll and add a 12% wood roll; carapace keeps its 50% stone roll. — `data/enemies.json`; `drops: carapace keeps its 50% stone roll`
- [x] The Widow pays a direct `bounty_resources` bounty plus its pickup groups; the old hardcoded seven pickups and stone bonus are gone. — `drops: the Widow pays 6 stone directly`, `... 6 wood directly`, `... 2 herbs directly`, `drops: the Widow still scatters her pickups`
- [x] A wood pickup can be collected during the night and adds exactly +1 wood. — `Game.update_pickups`; `drops: a wood pickup is worth exactly one wood`; OBSERVED in `production/qa/evidence/story-007-battle-drops/wood-drop-night-zoom.png` (a wood log, a herb and a berry lying in the firelight)
- [x] Drops that are not collected die at dawn and cannot be hoarded. — `Game.finish_dawn` clears `pickups`; `drops: dawn clears every uncollected pickup`
- [x] The loader rejects an unknown drop kind, a chance outside 0–1, a non-positive count, or a group with no picks. — `GameData._validate_drops`; four matching refusals in `_test_loader_refuses_a_bad_table`
- [x] An enemy with no drop table kills without error. — `drops: an enemy with no table still dies`, `drops: an enemy with no table drops nothing`

---

## Implementation Notes

- One `Enemies._drop_loot(game, e)` path replaces every hardcoded branch; keep splits, Widow's Brood and the boss claim untouched.
- Repair and patch costs do not change. Starting tuning: wood 0.12, carapace stone 0.5 — the sweep, not intuition, moves these.
- The `wood` art case reuses the existing wood icon; the icon count stays 16.

---

## Out of Scope

- New resources other than wood.
- Changing repair or patch costs.

---

## Files

- `data/enemies.json` — `drops` groups on every enemy, `bounty_resources` on the Widow
- `scripts/core/enemies.gd` — `_drop_loot` and `_pick_kind` replace every hardcoded drop
- `scripts/core/game.gd` — the `wood` pickup case in `update_pickups`
- `scripts/core/game_data.gd` — `_validate_bounty`, `_validate_drops`, `DROP_KINDS`
- `scripts/art/art_builder.gd` — the `wood` case in `draw_pickup`
- `scripts/autoload/debug.gd` — `--drop-demo` capture flag
- `tests/unit/battle_drops_test.gd` — 31 checks
- `tests/test_runner.gd` — `_test_battle_drops()`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/battle_drops_test.gd` — seeded rates, boss bounty, wood pickup +1, dawn expiry, schema refusal, no-table enemy.
**Status**: [x] Created and passing — `tests/unit/battle_drops_test.gd`, wired in as `_test_battle_drops()`. Full suite: 823 checks, 0 failures.

---

## Dependencies

- Depends on: `story-001-save-v5-and-dynamic-pads.md`
- Unlocks: 009
