# Epic: Sprite Library & Art Builder

> **Layer**: Presentation
> **GDD**: design/gdd/sprite-library.md
> **Architecture Module**: System 20 — `scripts/autoload/art_library.gd`, `scripts/art/art_builder.gd`
> **Status**: Ready
> **Stories**: 4 stories

## Overview

System 20 is the art source: it loads the vendored PNGs, bakes the procedural
art, and owns the one sprite registry that carries anchor, size, role, occlusion
and prop identity. The epic draws the seam between 20 and 21 so system 21 can
sort and draw without importing bake or world-assembly code. It is a pure
refactor under GDD R10: the suite passes before and after, and the world renders
pixel-identically. It ships no new art — systems 27, 28, 29 and 30 own content.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| ADR-0002: Native-2× registry and anchors (Accepted) | One `SpriteRecord` registry with integer render-pixel anchors, `role`, `occludes` and `prop_index`; vendored art draws 1:1 | HIGH |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-sprite-library-001 | One registry, owned by system 20, is the only source of anchor, size, role or prop identity | ADR-0002 ✅ |
| TR-sprite-library-002 | An anchor is an integer render-pixel count from the texture edges; a length, not an index | ADR-0002 ✅ |
| TR-sprite-library-003 | Role decides the pass; no code reads a sprite id prefix to learn a kind | ADR-0002 ✅ |
| TR-sprite-library-004 | The prop table is the registry's `PROP` rows; `prop_index` is 0-based, assigned at load, `-1` for an ACTOR | ADR-0002 ✅ |
| TR-sprite-library-005 | `_seq()` asserts a required sequence is non-empty; `_seq_optional()` tolerates a missing one | ADR-0002 ✅ |
| TR-sprite-library-006 | `validate_all()` runs at load in debug and release, calls `push_error` and registers no record; `anchor_of()` has no default | ADR-0002 ✅ |
| TR-sprite-library-007 | `bake(w, h, ox, oy, painter)` takes render pixels and returns `{texture, offset, size}` | ❌ No ADR |
| TR-sprite-library-008 | The background bakes at 960×540 directly; a painter may author at 480×270 but must multiply before it writes | ADR-0002 ✅ |
| TR-sprite-library-009 | Extraction boundary: 20 owns registry, validation, bake and loading; 21 owns sort, buffer, passes and `_blit_at` | ❌ No ADR |
| TR-sprite-library-010 | Pure refactor: suite green before and after, and the world renders identically | ❌ No ADR |
| TR-sprite-library-011 | Content is out of scope; systems 27–30 own the art | ❌ No ADR |
| TR-sprite-library-012 | `render_size = Vector2i(2 * sim_w, 2 * sim_h)`; vendored sprites are authored at 2× | ADR-0002 ✅ |
| TR-sprite-library-013 | `anchor_render` doubles the simulation anchor, except `ROWAN_ANCHOR`, which is already 2× | ADR-0002 ✅ |
| TR-sprite-library-014 | The rabbit anchor is the integer `(9, 16)` on an 18×16 texture, not `(8, 16)` | ADR-0002 ✅ |
| TR-sprite-library-015 | `prop_index` is the count of `PROP` records that precede this one | ADR-0002 ✅ |
| TR-sprite-library-016 | Bake offset `= Vector2(-ox, -oy)` | ❌ No ADR |

**5 untraced requirements.** Four are process or scope rules (R9, R10, R11) and
one is an API shape (R7). None blocks a story: `/stories` writes them with
`ADR: N/A — reason` or `Blocked` as appropriate.

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | SpriteRecord and the one anchor table | Logic | Ready | ADR-0002 |
| 002 | Validation and prop identity | Logic | Ready | ADR-0002 |
| 003 | The 20/21 seam: bake and boundary | Integration | Ready | ADR-0002 |
| 004 | Refactor proof | Visual/Feel | Ready | N/A |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of `design/gdd/sprite-library.md` verified
- Logic and Integration stories have passing tests in `tests/unit/sprite_library/`
  and `tests/integration/`
- AC-8's before-and-after screenshots retained in `production/qa/evidence/` with
  lead sign-off
- The suite reports the same check count with zero failures
