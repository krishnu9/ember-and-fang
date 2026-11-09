# Story 008: Wave flavour instead of enemy counts

> **Epic**: Ember & Fang — v1.4 Merchant and Free Slots
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.4 scope", item 7
**Requirement**: Brief MVP feature 7 (no enemy counts)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [x] No text in the game displays enemy counts before or during a wave — wave-start, intermission, HUD and Scout included. — `WaveRunner.wave_subtitle` deleted; `tests/unit/rowan_orders_test.gd::_test_wave_flavor` walks every built wave's text and fails on any enemy name.
- [x] Each wave carries an optional `"subtitle"` in `data/waves.json`; a wave without one renders an empty subtitle without error. — `wave_flavor` reads the key with an empty fallback; the test asserts `wave_flavor({"groups": []}) == ""`.
- [x] Wave-start and intermission banners show the wave number and the flavour line only. — OBSERVED in `production/qa/evidence/story-008-wave-flavour/wave-banner.png` ("WAVE 1" / "SOMETHING STIRS IN THE TREELINE").
- [x] The Scout report shows the wave count and the first wave's flavour, and is actually visible in the HUD and as a toast. — `Game._preview_text` plus the `_draw_hud` line; OBSERVED in `production/qa/evidence/story-008-wave-flavour/scout-report.png`.
- [x] Wave pips and `WAVE n` remain. — OBSERVED in the same banner capture (three pips, "NIGHT 1 — WAVE 1/3").

---

## Implementation Notes

- `WaveRunner.wave_subtitle` becomes `wave_flavor`; the count-building code goes with it.
- `next_wave_preview` is already computed and never rendered — add the HUD line and the toast rather than a new system.

---

## Out of Scope

- Changing wave composition or difficulty.
- Hiding wave numbers.

---

## Files

- `data/waves.json`
- `scripts/core/waves.gd`
- `scripts/core/game.gd`
- `scripts/ui/fx_view.gd`
- `scripts/autoload/debug.gd`
- `tests/unit/rowan_orders_test.gd`
- `tests/test_runner.gd`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: updated banner assertions in the suite plus a retained screenshot of a wave banner with no enemy counts.
**Status**: [x] Created — `_test_wave_flavor` in `tests/unit/rowan_orders_test.gd`, screenshots in `production/qa/evidence/story-008-wave-flavour/` (`wave-banner.png`, `scout-report.png`) with `stamp.txt`.

---

## Dependencies

- Depends on: `story-001-save-v5-and-dynamic-pads.md`
- Unlocks: 009
