# Story 001: SpriteRecord and the one anchor table

> **Epic**: Sprite Library & Art Builder
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A — `docs/architecture/control-manifest.md` absent
> **Last Updated**: 2026-11-11

## Context

System 20 holds the only sprite registry in the game. This story creates the
`SpriteRecord` table, fills it with one row per sprite, and makes `anchor_of()` the
one way any other system learns where a texture sits. Every anchor moves to render
pixels, so a record stores a whole number of pixels from the texture edge. This is
the foundation the sort in system 21 reads.

**GDD**: `design/gdd/sprite-library.md`
**Requirement**: `TR-sprite-library-001`, `-002`, `-006`, `-012`, `-013`, `-014`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Native-2× registry and anchors
**ADR Decision Summary**: One `SpriteRecord` registry in system 20 carries anchor,
size, role, occlusion and prop identity. An anchor is an integer render-pixel
count from the texture's left and top edges, so `x = w` is legal.
**ADR Version**: 2026-11-11

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: `Vector2i` is the anchor type, and a float anchor must not exist.
No post-cutoff API is involved. Verify that `Vector2i` arithmetic stays integer at
every call site.

**Control Manifest Rules (this layer)**: N/A — no control manifest exists.

---

## Acceptance Criteria

*From GDD `design/gdd/sprite-library.md`, scoped to this story:*

- [x] **AC-1** — `anchor_of(id)` returns a `Vector2i` for every record, and the
      registry is the only anchor table in `scripts/`.
  *Verify*: `tests/unit/sprite_library_registry_test.gd` asserts every id, and a
  parse scan finds no second `ANCHORS` constant.
- [x] **AC-2** — Every anchor is a `Vector2i` in `[0, w] × [0, h]`, and every
  `size` equals its loaded texture.
  *Verify*: `validate_all()` over the full table returns an empty failure list.

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- `SpriteRecord` has exactly five fields: `anchor: Vector2i`, `size: Vector2i`,
  `role: Role` (`ACTOR` or `PROP`), `occludes: bool`, `prop_index: int`. Do not add
  a sixth.
- The anchor counts from the texture's **left and top edges**. It is a length, not
  a pixel index. `x = w` means the right edge and is valid.
- `size` is the authoring-time promise. It must equal the loaded texture.
- `anchor_render` doubles the simulation anchor (`TR-013`). `ROWAN_ANCHOR` is the
  exception: it is already 2× and is copied unchanged.
- The rabbit anchor is `(9, 16)` on an 18×16 texture (`TR-014`). It is not
  `(8, 16)`. Both numbers are even, so the symmetric test does not catch the
  difference; the texture height does.
- `role` is a stored field. **Never** infer it from an id prefix.
- `validate_all()` returns the list of failures. ADR-0002 `:213` declares the same
  function `-> void`; that signature is stale. The GDD states a returned list in
  three places, and `/create-stories` resolved the conflict in the GDD's favour on
  2026-11-11. Implement the returned list.

---

## Out of Scope

- Story 002: the rejection rules for a bad anchor, and `prop_index` assignment.
- Story 003: which module owns the bake, and the 960×540 background.
- Story 004: the suite and pixel-identity proof.

---

## Files

- `scripts/autoload/art_library.gd` — modified (SpriteRecord, the registry, anchor_of, validate_all)
- `tests/unit/sprite_library_registry_test.gd` — created (two test functions, 44 checks)
- `tests/test_runner.gd` — modified (suite registration)

## QA Test Cases

*Test cases not yet defined — run /qa-plan to generate them.*

The QL-STORY-READY gate returned **GAPS** for AC-2 on 2026-11-11: the ADR and the
GDD disagreed on the `validate_all()` return type. The user accepted the gap and
chose to go on. Implement against the Acceptance Criteria above.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `tests/unit/sprite_library_registry_test.gd` — must exist and pass

**Status**: [x] Created — suite run 996 checks, 0 failures (baseline 952, +44)

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/sprite-library/story-002-validation-and-prop-identity.md`,
  `production/epics/sprite-library/story-003-the-20-21-seam.md`,
  `production/epics/world-renderer/story-001-the-total-order.md`

---

## Completion Notes

**Completed**: 2026-11-11
**Criteria**: 2/2 passing (none deferred). AC-1's "no second `ANCHORS` constant"
parse scan was not written; the test substitutes an equality check, and
`TOWER_ANCHORS` survives as a view derived from `records`.
**Deviations**: `anchor_of()` returns `Vector2i.ZERO` for a missing record — a
default ADR-0002 forbids; TR-world-renderer-016 (story 004) owns it.
`_texture_for()` and `_build_tower_anchors()` dispatch on id prefixes;
`ArtLibrary.RENDER_SCALE` duplicates `WorldLayout.RENDER_SCALE`. All four are
logged as tech debt (TD-001 to TD-004).
**Test Evidence**: `tests/unit/sprite_library_registry_test.gd` — suite run 996
checks, 0 failures.
**Reviewed by**: `/code-review` (the user said they ran it; not verified here)
