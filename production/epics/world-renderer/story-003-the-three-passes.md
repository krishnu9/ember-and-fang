# Story 003: The three passes and transform balance

> **Epic**: World Renderer
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A — `docs/architecture/control-manifest.md` absent
> **Last Updated**: 2026-11-12

## Context

`WorldView._draw()` paints in three fixed passes: the background, the pad
footprints, then the sorted objects. This story makes that order observable from a
recorded call log, so no source inspection is needed to check it. It also makes the
transform stack provable: every push has a pop, and the stack is empty at the end of
the frame.

**GDD**: `design/gdd/world-renderer.md`
**Requirement**: `TR-world-renderer-001`, `-002`, `-003`, `-004`, `-019`, `-028`,
`-039`, `-049`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Native-2× registry and anchors, then
ADR-0001: Depth sort key
**ADR Decision Summary**: ADR-0002 fixes the 2× authoring scale and the painter's
`RENDER_SCALE`. ADR-0001 fixes the pass structure: background, ground, sorted.
**ADR Version**: 2026-11-11

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: `draw_texture` on a `CanvasItem` with no transform draws at native
size. Verify that the background call carries no `draw_set_transform` before it.

**Control Manifest Rules (this layer)**: N/A — no control manifest exists.

---

## Acceptance Criteria

*From GDD `design/gdd/world-renderer.md`, scoped to this story:*

- [ ] **AC-3** — The recorded call log shows the R2 order, with no source
      inspection: `draw_texture(bg, Vector2.ZERO)` first under no transform, then
      each pad footprint, then one `_blit_at` per sorted entry in comparator order.
      The painter's transform at its first procedural call has scale
      `RENDER_SCALE`. A pass with no items logs no call.
  *Verify*: `tests/integration/world_renderer_pass_test.gd` injects
  `RecordingPainter` and `RecordingBlitter` into `WorldView` and asserts the log for
  `fixture_depth`, an empty-world fixture and `fixture_full_buffer`.
- [ ] **AC-15** — Every `push()` has a matching `pop()`, and every
      `draw_set_transform` is reset. The recorded transform-stack depth is 0 at the
      end of `_draw`, never goes negative, and `alpha` is 1.0 at the end of the
      frame.
  *Verify*: `tests/integration/world_renderer_pass_test.gd` reads the depth and
  alpha from `RecordingPainter` after `fixture_depth`, including a KO dog frame.

---

## Implementation Notes

*Derived from ADR-0001 and ADR-0002 Implementation Guidelines:*

- Pass 1 draws `game.world.bg` as one 960×540 texture at `Vector2.ZERO`, with no
  transform. It bypasses `CanvasPainter` and `_blit_at` (`TR-003`, `TR-028`).
- Pass 2 draws pad footprints only. It carries no silhouette, and a ground mark
  never enters the sorted pass (`TR-004`).
- Pass 3 sorts the scratch array with `depth_before` and blits each entry. An empty
  pass costs no sort and logs no call (`TR-002`).
- `WorldView._draw()` is the only place world geometry reaches the screen. It reads
  `Game` and never mutates it (`TR-001`).
- `push()` and `pop()` pair around every clipping or transform block, before every
  `return`. `draw_set_transform` is reset to `Vector2.ZERO` at the end of the block
  that set it.
- The flip transform is a mirroring transform. Its reset is the same
  `draw_set_transform(Vector2.ZERO)` call.
- Alpha is 1.0 at the end of the frame. The only alpha comes from the GDD's state
  table, and the KO dog is the single rotation.
- This pass draws no text, icon or menu. Systems 23 and 24 own those (`TR-049`).
- The KO dog frame is not a named fixture. Add one in the test.

---

## Out of Scope

- Story 001 and 002: the comparator, the ids and the buffer.
- Story 004: anchors and `_blit_at`.
- Story 005: health bars, which no longer draw in this node.

---

## Files

- `scripts/ui/world_view.gd` — pass structure, transform resets
- `tests/integration/world_renderer_pass_test.gd` — new, with `RecordingPainter`
  and `RecordingBlitter`
- `tests/test_runner.gd` — register the new suite

---

## QA Test Cases

*Written by qa-lead at story creation.*

- **AC-3**: Three passes and call order.
  - Given: `RecordingPainter` and `RecordingBlitter` injected into `WorldView`, with
    `fixture_depth`, an empty-world fixture and `fixture_full_buffer`.
  - When: `WorldView._draw()` runs.
  - Then: the ordered log shows `draw_texture(bg, Vector2.ZERO)` first under no
    transform, then each pad footprint, then one `_blit_at` per sorted entry in
    `depth_before` order. The painter's transform at its first procedural call has
    scale `RENDER_SCALE`. A pass with no items logs no call.
  - Edge cases: an empty world (two calls, or none for the empty passes), the full
    buffer, a title-phase frame.
  - Test: `tests/integration/world_renderer_pass_test.gd`.

- **AC-15**: Transform balance.
  - Given: `RecordingPainter` injected into `WorldView`, with `fixture_depth` and a
    test-local KO dog frame.
  - When: `WorldView._draw()` completes.
  - Then: every `push()` has a matching `pop()`. Every `draw_set_transform` is
    followed by a reset. The recorded stack depth is 0 at the end of `_draw` and
    never negative. `alpha` is 1.0 at the end of the frame.
  - Edge cases: the KO dog frame, which rotates; an early `return` on `game == null`.

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `tests/integration/world_renderer_pass_test.gd` — must exist and pass

**Status**: [x] Created — suite run 1891 checks, 0 failures (story 002 baseline 1878,
+13). Capture: `production/qa/evidence/story-003-the-three-passes/`.

---

## Dependencies

- Depends on: `production/epics/world-renderer/story-001-the-total-order.md`
- Unlocks: `production/epics/world-renderer/story-005-healthbars.md`

## Completion Notes

**Completed**: 2026-11-12
**Criteria**: 2/2 passing
- AC-3 — `world_renderer_pass_test.gd::_ac3_pass_order` and `::_ac3_painter_scale`
- AC-15 — `world_renderer_pass_test.gd::_ac15_push_pop_balance` and `::_ac15_null_game`

**Deviations**: ADVISORY — `_ac3_pass_order` collapsed consecutive equal blit lefts, because the dog's white hurt flash sits at its own left and is part of one entry. The order assertion is unchanged.
**Test Evidence**: `tests/integration/world_renderer_pass_test.gd` — suite 1891 checks, 0 failures at the time of implementation; the suite now reads 1969 with 0 failures
**Reviewed by**: `/code-review` on 2026-11-12, APPROVED WITH SUGGESTIONS
**Run result**: OBSERVED — the three passes draw the world in order with no script error (`production/qa/evidence/story-003-the-three-passes/world-after-three-passes.png`)
