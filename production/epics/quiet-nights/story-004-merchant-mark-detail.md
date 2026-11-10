# Story 004: Merchant mark detail pane

> **Epic**: Ember & Fang — v1.5 Refinement
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-10

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.5 scope", item 2
**Requirement**: Brief MVP feature 2 (merchant mark detail pane)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [ ] Mark rows stay one line: name, verb and `held/cap` exactly as now. No row grows.
- [ ] Selecting a row shows that mark's full effect text and its numeric parameters in a detail strip inside the merchant panel.
- [ ] The strip shows the held/cap and the price, and updates as the selection moves.
- [ ] The strip fits the panel: `menu_layout()` reserves its height, so a six-row camp list still does not leave the frame and no line is clipped.
- [ ] Every one of the 12 marks renders a non-empty detail line; a mark with no `params` shows its `desc` rather than a blank strip.
- [ ] A sold-out mark keeps its "SOLD TODAY" row and its detail stays readable.
- [ ] Retained screenshot in `production/qa/evidence/story-004-merchant-mark-detail/` shows a selected mark with its detail strip.

---

## Implementation Notes

- `build_merchant_marks_menu` builds `label`, `desc` (`verb · held/cap`) and `cost`. The mark's own `desc` and `params` from `data/fang_marks.json` are never displayed today; carry them onto the option as a `detail` value.
- `menu_layout()` computes `height = 48 + n * row_h + 22`; add the strip's height there so the panel grows, and expose the strip rect alongside `rows`.
- `_draw_menu` draws rows from `layout["rows"]`; the strip goes below the last row, above the footer line.
- Only the marks menu gets a strip. Camp and trades menus keep their current layout.

---

## Out of Scope

- Two-line mark rows, or a scrolling description.
- Showing mark details outside the merchant.
- Changing mark prices, stock or the one-a-day rule.

---

## Files

- `scripts/core/game.gd` — `detail` and `stock` on the mark option, `_mark_detail` composing the strip text, `menu_layout` reserving the strip
- `scripts/ui/fx_view.gd` — `_draw_detail_strip` and the call that places it under the rows
- `scripts/autoload/debug.gd` — `--menu-index` capture flag added (deviates: verification aid)
- `tests/unit/merchant_detail_test.gd` — 6 test functions, 20 checks
- `tests/test_runner.gd` — `_test_merchant_detail()` wired

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: retained screenshot of the marks menu with a selected row and its detail strip.

---

## Dependencies

- Depends on: None
- Unlocks: `story-005-v1-5-sweep.md`

---

## Completion Notes

**Completed**: 2026-11-10
**Criteria**: 7/7 passing
**Deviations**: `scripts/autoload/debug.gd` gained a `--menu-index=N` capture flag so a strip that follows the selection could be captured unattended, matching the existing `--open-menu` family; it is listed under Files. The strip is empty while BACK is selected — no mark is highlighted, so there is no mark to describe, and the panel deliberately keeps its height rather than jumping.
**Test Evidence**: `tests/unit/merchant_detail_test.gd` — suite green, 952 checks, 0 failures. Screenshots `production/qa/evidence/story-004-merchant-mark-detail/01-marks-detail-first-offer.png` (GUARD selected: "STANDING STILL TURNS THE BLOW" / "STILL 0.6  ·  REDUCTION 0.25", `0/2`, 2 wood and 3 herbs) and `02-marks-detail-third-offer.png` (ECHO STEP selected: "YOUR DASH STRIKES AGAIN WHERE IT BEGAN" / "DELAY 0.3  ·  RATIO 0.6  ·  RADIUS 24.0", `0/1`, 4 wood and 2 herbs) — the same panel, a different selection, a different strip.
**Reviewed by**: self, no independent review
