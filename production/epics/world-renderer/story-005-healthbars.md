# Story 005: HealthBars — node, geometry and colours

> **Epic**: World Renderer
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: N/A — `docs/architecture/control-manifest.md` absent
> **Last Updated**: 2026-11-12

## Context

Health bars draw inside `WorldView`, so the night mask covers them. This story moves
them into a `HealthBars` node that sits after `LightView` and before `FxView`. The
records come from one pure function, so a test reads them without a node. The bar
also loses its hue: a camp-built tower is cream on ink, never green or red.

**GDD**: `design/gdd/world-renderer.md`
**Requirement**: `TR-world-renderer-017`, `-041`, `-043` to `-048`, `-050`, `-051`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: N/A — this is a presentation change fully
specified by GDD R16 and UI-1 to UI-8. The architecture review of 2026-11-11 ruled
that it needs no ADR.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: Sibling order in the scene sets the draw order. Verify the node
order on the live scene, not only in code. `CanvasItem.z_index` is not the tool here.

**Control Manifest Rules (this layer)**: N/A — no control manifest exists.

---

## Acceptance Criteria

*From GDD `design/gdd/world-renderer.md`, scoped to this story:*

- [ ] **AC-8** — Enemy, Widow and tower bars draw in `HealthBars`, which sits after
      `LightView` and before `FxView` in the node tree, and a bar keeps full value
      under the night mask.
  *Verify*: `tests/integration/world_renderer_pass_test.gd` asserts the sibling order
  and the call log, plus the retained screenshot
  `world-renderer-bars-above-mask-<run-date>.png` from `fixture_depth` at night,
  with lead sign-off.
- [ ] **AC-9** — Bar geometry is in render pixels: tower fill 32×4 with a 2-px
      border, top edge `2·tower.y − 92`; enemy fill 32×4, top `2·e.y − 34`; boss
      fill 80×4, top `2·e.y − 68`. An enemy with `hp` above `maxHp` fills to exactly
      1.0 and never past the border.
  *Verify*: `tests/unit/world_renderer_bar_test.gd` asserts each record's `x`, `y`
  and `w` for a tower at `(120, 200)`, a spider and the Widow, then asserts
  `pct == 1.0` for `hp = maxHp + 10` on an armored enemy.
- [ ] **AC-10** — A broken tower produces no record, and a tower with `maxHp <= 0`
      produces no record. A healthy boss or armored enemy always produces one.
  *Verify*: `tests/unit/world_renderer_bar_test.gd` over four fixtures: broken,
  `maxHp == 0`, healthy armored, healthy boss.
- [ ] **AC-13** — A tower bar records `cream` on `ink` and no `green4`, `green` or
      `red`; an enemy bar records `eye`; the boss records `red`. The 40% mark is one
      `cream3` column, 2 render pixels wide, at `left + roundf(0.4 · w)`.
  *Verify*: `tests/unit/world_renderer_bar_test.gd` asserts every record's colours
  against the art bible names, plus the retained screenshot
  `world-renderer-tower-bar-<run-date>.png` at night, with lead sign-off.

---

## Implementation Notes

*Derived from GDD R16 and UI-1 to UI-8:*

- `HealthBars.build(game) -> Array` is pure. It reads `Game` and a render scale,
  holds no node reference, and returns an empty array when `game == null` (`UI-8`).
- Each record is `{x, y, w, pct, color, kind}` in render pixels.
- `build()` multiplies the simulation coordinate by `RENDER_SCALE` once. The drawing
  node applies no scale (`UI-2`).
- Fill sizes: tower 32×4, enemy 32×4, boss 80×4, each inside a 2-pixel `ink` border
  on every side (`UI-2`).
- Top edges: tower `2·tower.y − 92`, enemy `2·e.y − 34`, boss `2·e.y − 68` (`UI-2`).
- **AC-9 does not state the horizontal rule.** The QA gate flagged it on 2026-11-11
  and the user accepted it. The current code settles it: a bar is centred on its
  owner (`world_view.gd:115–118` and `:384–387`). The fill's left is
  `2·owner.x − w/2`, and the border's left is one render pixel further left. The
  record's `x` is the **fill's** left edge.
- Fill width is `roundf(w · pct)`, clamped to `[0, w]` (`UI-4`). Below `1 / (2·w)`
  the fill rounds to 0 and the bar shows its border alone.
- A bar draws only when its owner is damaged. An armored or boss enemy always shows
  one (`UI-3`). A broken tower shows none, and `maxHp <= 0` shows none.
- Tower colours: `cream` fill, `ink` border, `cream3` 40% mark (`UI-5`). Enemy:
  `eye`. Boss: `red`. **No tower bar uses `green4`, `green` or `red`.**
- The 40% mark is one `cream3` column, 2 render pixels wide, the border's full
  height, at `left + roundf(0.4 · w)` (`UI-5`).
- A bar is never covered, by a prop or by the night mask (`UI-7`). The node order
  gives this, so verify the order on the scene.
- The 2-pixel mark width cannot be confirmed from a screenshot alone. Assert it in
  the record test.

---

## Out of Scope

- Story 003: the three world passes. This node draws after them.
- Story 004: anchors and `_blit_at`. This node draws rectangles, not textures.
- Any HUD or menu. Systems 23 and 24 own those.

---

## Files

- `scripts/ui/health_bars.gd` — new: `build()`, `fill_width()`, `_draw`
- `scripts/ui/world_view.gd` — the three bar sites removed
- `scenes/main.tscn` — `HealthBars` node between `LightView` and `FxView`
- `scripts/main.gd` — the node handle and its `game` assignment
- `tests/unit/world_renderer_bar_test.gd` — new
- `tests/integration/world_renderer_pass_test.gd` — sibling-order assertion added
- `tests/staging/health_bars_stage.gd`, `.tscn` — new capture harness
- `tests/test_runner.gd` — register the new suite

---

## QA Test Cases

*Test cases not yet defined — run /qa-plan to generate them.*

The QL-STORY-READY gate returned **GAPS** for AC-9 on 2026-11-11: the GDD never
states the bar's horizontal position rule. The user accepted the gap and chose to go
on. Implement against the Acceptance Criteria above, with the Implementation Notes'
rule taken from the current bar code.

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- `tests/unit/world_renderer_bar_test.gd` — must exist and pass
- `production/qa/evidence/world-renderer-bars-above-mask-<run-date>.png`
- `production/qa/evidence/world-renderer-tower-bar-<run-date>.png`
- Lead sign-off on both captures

**Status**: [x] Created — suite run 1969 checks, 0 failures (story 004 baseline 1946,
+23). Captures: `production/qa/evidence/story-005-healthbars/`.

---

## Dependencies

- Depends on: `production/epics/world-renderer/story-003-the-three-passes.md`,
  `production/epics/sprite-library/story-003-the-20-21-seam.md`
- Unlocks: None

## Completion Notes

**Completed**: 2026-11-12
**Criteria**: 4/4 passing
- AC-8 — `world_renderer_pass_test.gd::_ac8_sibling_order`, plus OBSERVED in `production/qa/evidence/story-005-healthbars/world-renderer-bars-above-mask-2026-11-12.png`
- AC-9 — `world_renderer_bar_test.gd::_ac9_geometry` and `::_ac9_box`
- AC-10 — `world_renderer_bar_test.gd::_ac10_no_record`
- AC-13 — `world_renderer_bar_test.gd::_ac13_colours` and `::_ac13_mark`, plus OBSERVED in `production/qa/evidence/story-005-healthbars/world-renderer-tower-bar-2026-11-12.png`

**Deviations**: ADVISORY — AC-9 never states the horizontal rule. The record's `x` is the fill's left edge, `2·owner.x − w/2`, with the border one render pixel further left. The story's Implementation Notes take this from the pre-existing bar code.
**Test Evidence**: `tests/unit/world_renderer_bar_test.gd` — suite 1969 checks, 0 failures
**Reviewed by**: `/code-review` on 2026-11-12, APPROVED WITH SUGGESTIONS
**Run result**: OBSERVED — bars draw above the night mask, cream on ink with the 40% mark visible (`production/qa/evidence/story-005-healthbars/`)
**Note**: the qa-tester gate found the 40% mark, the fill height and the border covered by a constant only. `mark_left()`, `_ac13_mark` and `_ac9_box` close that gap.
