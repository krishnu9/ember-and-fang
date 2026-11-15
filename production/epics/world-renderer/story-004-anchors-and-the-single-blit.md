# Story 004: Anchors and the single blit

> **Epic**: World Renderer
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: N/A — `docs/architecture/control-manifest.md` absent
> **Last Updated**: 2026-11-12

## Context

`WorldView` has two blit helpers, and six sites pre-round a coordinate before they
blit. This story deletes both helpers, replaces every texture draw with one
`_blit_at`, and rounds exactly once. It also deletes the `Vector2(32, 64)` fallback,
so a missing anchor fails loud instead of drawing in the wrong place.

**GDD**: `design/gdd/world-renderer.md`
**Requirement**: `TR-world-renderer-010` to `-016`, `-023` to `-038`, `-040`, `-042`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Native-2× registry and anchors
**ADR Decision Summary**: One `_blit_at(tex, x, y, anchor, flip, alpha)` draws every
texture. `blit_left = flip ? cx + anchor.x - w : cx - anchor.x`, `blit_top = cy -
anchor.y`, with `cx` and `cy` rounded once. Flip is a mirroring transform.
**ADR Version**: 2026-11-11

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: `draw_set_transform` with `Vector2(-1, 1)` mirrors about the
origin, so the position must be `blit_left + w`. Verify no blur appears after the
single integer round.

**Control Manifest Rules (this layer)**: N/A — no control manifest exists.

---

## Acceptance Criteria

*From GDD `design/gdd/world-renderer.md`, scoped to this story:*

- [ ] **AC-6** — Every anchor is a `Vector2i`, so a non-integer anchor cannot exist.
      Each anchor lies in `[0, w] × [0, h]` and its `size` matches the loaded
      texture. A symmetric anchor on an odd-width texture is **rejected**, because
      exact mirroring needs a half-integer anchor. `validate_all()` returns a
      failure list and registers no record for a bad sprite; it does not rely on
      `assert()`.
  *Verify*: `tests/unit/world_renderer_anchor_test.gd` iterates every record against
  its texture size and parity, and feeds `validate_all()` one out-of-range anim, one
  wrong `size` and one odd-width symmetric anchor.
- [ ] **AC-7a** — `WorldView` defines no `_blit` and no `_blit_scaled`. Every texture
      draw calls `_blit_at`, except the KO dog at `world_view.gd:195–196`. The tower
      anchor is read through `anchor_of()`, so no `Vector2(32, 64)` default exists.
  *Verify*: `tests/unit/world_renderer_anchor_test.gd` greps the parsed script for
  both deleted symbols and drives the eleven inventory sites through
  `RecordingBlitter`.
- [ ] **AC-7b** — The F2 and F3 fixtures hold: a dog at `(240.0, 200.0)` with anchor
      `(20, 48)` on a 40×48 texture blits at `(460, 352)`, the flipped result is
      identical, and the F3 rect equals that blit.
  *Verify*: `tests/unit/world_renderer_anchor_test.gd` asserts both branches and the
  F3 equality against the exact rect.

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- The blit:

  ```text
  cx = RENDER_SCALE * x            cy = RENDER_SCALE * y
  blit_left = flip ? cx + anchor.x - w   :  cx - anchor.x
  blit_top  = cy - anchor.y
  ```

- Round `cx` and `cy` once, then subtract the integer anchor. With an integer
  anchor, `round(cx) - a.x` equals `round(cx - a.x)`. Never round an intermediate
  twice. This is GDD R14a's single round.
- Flip is a mirroring transform, not a moved rectangle:

  ```gdscript
  draw_set_transform(Vector2(blit_left + w, blit_top), 0.0, Vector2(-1, 1))
  draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, alpha))
  draw_set_transform(Vector2.ZERO)
  ```

- Use a symbol-boundary match for `_blit`. A plain substring search also matches
  `_blit_at`.
- The KO dog at `world_view.gd:195–196` is the **single** exemption. It rotates 90°.
- `anchor_of()` has no default. A missing record calls `push_error` and skips.
- No filtering, no smoothing, no colour operation, no glow, no dither, and no
  resize of the composed surface on this path.
- One texture pixel is one render pixel. No pass draws at another scale.
- **AC-6 has a known contradiction.** ADR-0002 `:213` declares `validate_all() ->
  void`; the criterion says it returns a failure list. The QA gate flagged this on
  2026-11-11 and the user accepted it. The GDD's returned list is the specification;
  the ADR signature is stale. Implement the returned list.
- The "does not rely on `assert()`" clause needs a source check. A parse scan for
  `assert(` inside `validate_all` is the cheap proof.

---

## Out of Scope

- Story 001 and 002: the comparator, ids and the buffer.
- Story 003: the pass order and the transform stack, except the resets this story
  adds around the flip.
- Story 005: health bars.
- The registry itself, which story 001 of the Sprite Library epic builds.

---

## Files

- `scripts/ui/world_view.gd` — `_blit_at`, eleven inventory sites, six rounding
  sites, the deleted helpers and the deleted fallback
- `tests/unit/world_renderer_anchor_test.gd` — new
- `tests/integration/world_renderer_pass_test.gd` — expected blit lefts recomputed
  from the real anchors
- `tests/test_runner.gd` — register the new suite

---

## QA Test Cases

*Test cases not yet defined — run /qa-plan to generate them.*

The QL-STORY-READY gate returned **GAPS** for AC-6 on 2026-11-11: the ADR and the
GDD disagreed on the `validate_all()` return type. The user accepted the gap and
chose to go on. Implement against the Acceptance Criteria above, with the
Implementation Notes' resolution of AC-6.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `tests/unit/world_renderer_anchor_test.gd` — must exist and pass

**Status**: [x] Created — suite run 1946 checks, 0 failures (story 003 baseline 1891,
+55). Capture: `production/qa/evidence/story-004-anchors-and-the-single-blit/`.

---

## Dependencies

- Depends on: `production/epics/sprite-library/story-001-sprite-record-and-anchor-table.md`,
  `production/epics/sprite-library/story-003-the-20-21-seam.md`
- Unlocks: None

## Completion Notes

**Completed**: 2026-11-12
**Criteria**: 3/3 passing
- AC-6 — `world_renderer_anchor_test.gd::_ac6_anchors_are_in_range`, `::_ac6_validate_rejects`, `::_ac6_validate_has_no_assert`
- AC-7a — `::_ac7a_no_old_helpers` and `::_ac7a_no_fallback`
- AC-7b — `::_ac7b_dog_rect`

**Deviations**: None
**Test Evidence**: `tests/unit/world_renderer_anchor_test.gd` — suite 1946 checks, 0 failures at the time of implementation; the suite now reads 1969 with 0 failures
**Reviewed by**: `/code-review` on 2026-11-12, APPROVED WITH SUGGESTIONS
**Run result**: OBSERVED — the camp draws at the new anchors with no misplaced sprite (`production/qa/evidence/story-004-anchors-and-the-single-blit/world-after-anchors.png`)
**Note**: every blitted sprite has a registry record, so no constant anchor fallback was needed.
