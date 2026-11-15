# Story 003: The 20/21 seam — bake and boundary

> **Epic**: Sprite Library & Art Builder
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A — `docs/architecture/control-manifest.md` absent
> **Last Updated**: 2026-11-12

## Context

Today `art_builder.gd` both bakes art and draws it. This story cuts the file at one
line: system 20 keeps loading, validation and the bake; system 21 keeps the sort,
the passes and `_blit_at`. A parse scan proves the cut, so the boundary cannot
quietly regrow. The same story fixes the background bake at 960×540, so no
composed surface is ever scaled again.

**GDD**: `design/gdd/sprite-library.md`
**Requirement**: `TR-sprite-library-007`, `-008`, `-009`, `-016`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Native-2× registry and anchors
**ADR Decision Summary**: Procedural props are baked at 960×540 and never authored
at 480×270 and then scaled. System 20 owns the registry, validation, bake and
loading; system 21 owns the draw.
**ADR Version**: 2026-11-11

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: `SubViewport` and `ImageTexture` sizes are integer. Confirm the
baked surface reports 960×540, not 480×270. The violation site is
`art_builder.gd:905–912`.

**Control Manifest Rules (this layer)**: N/A — no control manifest exists.

---

## Acceptance Criteria

*From GDD `design/gdd/sprite-library.md`, scoped to this story:*

- [ ] **AC-5** — `art_builder.gd` contains no `_draw` and no reference to
  `WorldView`; `world_view.gd` contains no bake.
  *Verify*: a parse scan over both files for the forbidden symbols.
- [ ] **AC-7** — The background bake authors at 960×540, and no `scale()` call runs
  on the composed surface.
  *Verify*: the bake returns a 960×540 surface, and a parse scan finds no
  `scale(` in the world bake path.

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- The bake API is `bake(w, h, ox, oy, painter)` in render pixels. It returns
  `{texture, offset, size}` (`TR-007`).
- The bake offset is `Vector2(-ox, -oy)` (`TR-016`).
- A painter may author at 480×270, but it must multiply by `RENDER_SCALE` before it
  writes (`TR-008`). The surface it writes to is 960×540.
- The scan reads the parsed script, not the raw text. A comment or a string that
  names `_draw` is not a violation.
- The `world_view.gd` scan looks for the `bake` identifier. The `art_builder.gd`
  scan looks for `_draw` and `WorldView`.
- Procedural art keeps `CanvasPainter` and is scaled by `RENDER_SCALE`. Vendored art
  draws 1:1 at native 2×. These two paths never share a blit.
- `_blit` and `_blit_scaled` are deleted in system 21, not here. This story only
  moves code and fixes the bake size.

---

## Out of Scope

- Story 001 and 002: the registry and its validation.
- Story 004: the suite and pixel-identity proof.
- Story 004 of the World Renderer epic: `_blit_at` and the inventory sites.

---

## Files

- `scripts/art/art_builder.gd` — modified (render-pixel coordinates, `_r()` conversion, no surface transform)
- `tests/integration/sprite_library_seam_test.gd` — created (4 test functions, 14 checks)
- `tests/test_runner.gd` — modified (suite registration)
- `scripts/ui/world_view.gd` — unchanged (the scan found no `bake` reference)

## QA Test Cases

*Written by qa-lead at story creation.*

- **AC-5**: `art_builder.gd` contains no `_draw` and no reference to `WorldView`;
  `world_view.gd` contains no bake.
  - Given: the parsed scripts `scripts/art/art_builder.gd` and
    `scripts/ui/world_view.gd`.
  - When: the test scans each file for the forbidden symbols. `art_builder.gd`:
    `_draw` and `WorldView`. `world_view.gd`: the `bake` identifier.
  - Then: `art_builder.gd` has no `_draw` and no reference to `WorldView`.
    `world_view.gd` has no `bake` identifier. Parse the script tree, so comments
    and strings do not count.
  - Edge cases: a comment that names a forbidden symbol must not fail the scan.
  - Test: `tests/integration/sprite_library_seam_test.gd`.

- **AC-7**: The background bake authors at 960×540, and no `scale()` call runs on
  the composed surface.
  - Given: the world bake path, `build_world_surface()` in
    `scripts/art/art_builder.gd`. ADR-0002 names `art_builder.gd:905–912` as the
    violation site.
  - When: the test runs the background bake and scans that bake path.
  - Then: the returned surface is 960×540, and the scan finds no `scale(` call in
    the world bake path.
  - Edge cases: a 480×270 authoring painter must still produce a 960×540 surface.
  - Test: `tests/integration/sprite_library_seam_test.gd`.

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `tests/integration/sprite_library_seam_test.gd` — must exist and pass

**Status**: [x] Created — suite run 1025 checks, 0 failures (story 002 baseline 1011, +14)

---

## Dependencies

- Depends on: `production/epics/sprite-library/story-001-sprite-record-and-anchor-table.md`
- Unlocks: `production/epics/sprite-library/story-004-refactor-proof.md`,
  `production/epics/world-renderer/story-004-anchors-and-the-single-blit.md`,
  `production/epics/world-renderer/story-005-healthbars.md`

## Completion Notes

**Completed**: 2026-11-12
**Criteria**: 2/2 passing
- AC-5 — `sprite_library_seam_test.gd::_ac5_art_builder_has_no_draw` and `::_ac5_no_cross_imports`; the scans strip comments and strings first
- AC-7 — `sprite_library_seam_test.gd::_ac7_surface_is_960x540` and `::_ac7_no_scale_call_in_world_bake`

**Deviations**:
- ADVISORY — the picture changed. 27,323 of 518,400 background pixels differ from the
  pre-epic bake, concentrated in the foliage bands. The `line`, `circle` and
  `ellipse` primitives no longer double each authored row, because the retired
  transform is gone. `px()` rectangles are identical. This is GDD R8 working as
  written. It contradicts R10 and AC-8, which claim pixel identity; both cannot hold.
  The full comparison is in `production/qa/evidence/sprite-library-evidence.md`.

**Test Evidence**: `tests/integration/sprite_library_seam_test.gd` — suite 1025 checks,
0 failures at the time of implementation; the suite now reads 1878 with 0 failures
**Reviewed by**: self, no independent review
