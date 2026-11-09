# Story 002: Buildable ground, placement mode and salvage

> **Epic**: Ember & Fang — v1.4 Merchant and Free Slots
> **Status**: Complete
> **Layer**: Foundation → Core
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.4 scope", item 1
**Requirement**: Brief MVP feature 1 (free slot placement)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [x] No empty pad is ever drawn; the HUD reads `SLOTS AVAILABLE — N`. — OBSERVED in `evidence/story-002-buildable-ground-and-placement/placement-day.png`
- [x] `B` enters placement mode in day or dusk only (free slot, no menu, not paused); `B`/`Escape` cancels, and `Escape` cancels placement before it opens the pause menu. — `game.gd:begin_placement`, `cancel_placement`; `placement_test.gd`
- [x] Buildable ground is marked only while placing: 14–42 px from the lanes, clear of the tent, campfire, dog spawn and resource nodes, inside the world bounds. — `world_layout.gd:buildable_spots`; `placement_test.gd`; OBSERVED in `placement-dusk.png`
- [x] Standing on a marked spot draws a brighter marker; `E` there opens the tower menu and builds via `try_place_build`, which pays only the tower's price. — `game.gd:update_placement`, `try_place_build`; `placement_test.gd`; OBSERVED in `placed-tower.png`
- [x] Placing with no free slot, at night, or on an invalid/occupied spot is refused with a toast and creates no pad. — `placement_test.gd`
- [x] Salvaging a tower removes its pad, returns the slot, and closes the menu. — `towers.gd:sell`; `placement_test.gd`; OBSERVED in `salvage-returns-slot.png`
- [x] The tutorial build beat targets a build spot; title and harvest hints name `B`. — `tutorial.gd`; `placement_test.gd`

---

## Implementation Notes

- Spots are derived once per world (`world.build_spots`, 24 px grid) with `WorldLayout._distance_to_lanes`; pad-to-pad spacing (28 px) is a dynamic check.
- Markers are drawn in `FxView` above the lighting layer — `WorldView` sits under the dusk darkness and would make placement unusable at dusk.
- `try_build` remains the only place a tower is paid for; `try_place_build` wraps it and erases the pad on failure.
- Extract the tower rows from `build_pad_menu` into a shared `_tower_build_options` helper; the empty-pad build branch is no longer reachable in normal play.
- Placement mode early-returns from `update_interaction`, so holding `E` cannot gather or open the tent.

---

## Out of Scope

- Story 003: the merchant replacing the tent's camp-only menu.
- Free towers: placing is free, the tower is not.

---

## Files

- `scripts/core/game.gd`
- `scripts/core/world.gd`
- `scripts/core/world_layout.gd`
- `scripts/core/towers.gd`
- `scripts/core/tutorial.gd`
- `scripts/autoload/input_setup.gd`
- `scripts/autoload/debug.gd`
- `scripts/art/art_builder.gd`
- `scripts/ui/fx_view.gd`
- `scripts/ui/world_view.gd`
- `tests/unit/placement_test.gd`
- `tests/unit/slot_budget_test.gd`
- `tests/unit/interaction_rules_test.gd`
- `tests/test_runner.gd`
- `production/qa/evidence/story-002-buildable-ground-and-placement/`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: `tests/unit/placement_test.gd` for the rules, plus retained screenshots in `production/qa/evidence/` of the markers in day and dusk, a placed tower, and salvage returning the slot.
**Status**: [x] Created — `tests/unit/placement_test.gd`; `production/qa/evidence/story-002-buildable-ground-and-placement/` (`placement-day.png`, `placement-dusk.png`, `placed-tower.png`, `salvage-returns-slot.png`)

---

## Dependencies

- Depends on: `story-001-save-v5-and-dynamic-pads.md`
- Unlocks: 003
