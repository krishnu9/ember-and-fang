# Sprite Library & Art Builder

> **Status**: In Design
> **Author**: Claude Code + user
> **Last Updated**: 2026-11-11
> **Last Verified**: 2026-11-11
> **Layer**: Presentation
> **Priority**: MVP
> **Category**: Presentation
> **Depends On**: 2 (Palette), 4 (Game Data)
> **Depended On By**: 21 (World Renderer), 27 (Native-2× Prop Pipeline), 28 (World Assembly), 29 (Camp Art Set), 30 (Ground & Decals)
> **Governing ADRs**: ADR-0002 (native-2× registry and anchors), ADR-0001 (depth sort key)

## Summary

System 20 is the art source. It loads the vendored PNGs, bakes the procedural
art, and owns the one sprite registry: anchor, size, role, occlusion and prop
identity. System 21 is the art sink. It sorts and draws, and reads nothing but
the registry.

The v1.6 rework draws the seam between them. `art_builder.gd` holds bake, draw
and world assembly in one 959-line file, and `world_view.gd` holds its own
anchor rules. After the rework, 20 bakes and validates, 21 draws, and neither
imports the other's internals.

System 20 ships **no new art**. Content belongs to systems 27, 28, 29 and 30.

## Overview

Two files carry the system today:

- `scripts/autoload/art_library.gd` (190 lines) loads the Aseprite output from
  `assets/sprites/`, caches the 1:1 textures, and holds `TOWER_ANCHORS` and
  `ROWAN_ANCHOR` as **simulation** units.
- `scripts/art/art_builder.gd` (959 lines) bakes procedural art into
  `PixelSurface`, draws into `CanvasPainter`, and assembles the world
  background.

Both are correct and both are the wrong shape. The anchor table is in the wrong
unit, and it lives in two places. The bake, the draw and the world assembly are
one file, so system 21 cannot depend on the bake without also depending on the
world. This GDD fixes the boundary and the units. It changes no pixel.

## Detailed Design

### R1 — One registry, keyed by sprite id

The registry is a single table. System 20 owns it. It is the only source of an
anchor, a size, a role or a prop identity in the project.

```gdscript
## One row of the sprite registry. System 20 owns the table.
class SpriteRecord:
    enum Role { ACTOR, PROP }

    var anchor: Vector2i      ## pixel count from the texture's left/top edges
    var size: Vector2i        ## authoring-time promise, asserted against the texture
    var role: Role = Role.PROP
    var occludes: bool = false
    var prop_index: int = -1  ## rank-2 identity. -1 for an ACTOR
```

The field set and their meaning are fixed by ADR-0002. This GDD does not
restate the schema; it states who fills it and when.

### R2 — An anchor is a render-pixel count

An anchor is an integer number of pixels from the texture's left edge and from
its top edge. It is a **length**, not a pixel index. `x = w` is legal and means
"the right edge". Every anchor is a `Vector2i`.

The three `TOWER_ANCHORS` and `ROWAN_ANCHOR` in `art_library.gd` are simulation
units today. They convert to render pixels under F2.

### R3 — Role decides the pass; the sprite id never does

An `ACTOR` record is always drawn in the sorted pass. A `PROP` record follows
its `occludes` flag: `true` joins the sorted pass at rank 2, `false` is painted
into the background bake.

**No code reads a sprite id prefix to learn a kind.** A sprite added without a
record must fail loudly, not take a guessed branch.

### R4 — The prop table is the registry's `PROP` rows

There is no second table. `prop_index` is a 0-based position among the `PROP`
records, in table order, assigned once at load. An `ACTOR` keeps `-1`.

This resolves design OQ-5, which left the prop table unowned.

### R5 — Loading is explicit about what is required

- `_seq(prefix)` loads a numbered sprite sequence and **asserts** that it is
  non-empty. Required art that is missing is a build error.
- `_seq_optional(prefix)` tolerates a missing sequence and returns empty.

Every sprite in the shipped game is required. Optional exists for art that a
later system adds.

**Required frames are counted, not just checked for non-empty.** `_seq` stops at
the first missing number in silence, so a gap in the middle of a sequence
returns a shorter array and loads without error. `ArtLibrary._ready()` therefore
asserts an explicit count for every required sequence.

The dog's seven sequences are required as a set (ADR-0004):

| Sequence | Frames | Purpose |
| --- | --- | --- |
| `idle` | 4 | standing, breathing |
| `run` | 6 | locomotion |
| `attack` | 6 | the bite/sword strike |
| `hurt` | 4 | the damage reaction |
| `bark` | 4 | the bark verb |
| `eat` | 4 | the berry verb |
| `ko` | 6 | the knock-out collapse |

### R6 — Validation runs at load, in debug and in release

`validate_all()` walks every record and returns a list of failures. It does not
use `assert()` as its release path. For each failure it calls `push_error` and
**registers no record**.

| Rule | On failure |
|---|---|
| `anchor` is a `Vector2i` | Reject — the type makes a non-integer impossible |
| `anchor.x` in `[0, w]`, `anchor.y` in `[0, h]` | Reject |
| `size` equals the loaded texture's size | Reject |
| A symmetric anchor (`x == w/2`) on an odd `w` | Reject — exact mirroring needs a half pixel |
| A missing record for a sprite the view asks for | `push_error`, skip that sprite, draw no default |

`anchor_of(id)` has **no default**. The build's `Vector2(32, 64)` tower fallback
at `world_view.gd:127` is removed.

### R7 — The bake API

```gdscript
## Bakes procedural art at native 2x. Returns {texture, offset, size}.
func bake(w: int, h: int, ox: int, oy: int, painter: Callable) -> Dictionary
```

- `w` and `h` are **render** pixels. `ox` and `oy` are the anchor.
- The result carries `offset = Vector2(-ox, -oy)` and `size = Vector2(w, h)`.
- A bake painter draws in the surface's own coordinates and never scales.
- The bake surface is `PixelSurface`; the live path is `CanvasPainter`. Both are
  the two backends, and this API is the only place a bake selects one.

### R8 — The background bakes at 960×540

`build_world_surface()` authors the clearing in 480×270 simulation coordinates
and then calls `s.scale(RENDER_SCALE, RENDER_SCALE)` on the composed surface
(`art_builder.gd:907–912`). That is a runtime upscale of finished pixels, and
it enlarges every single-pixel detail to a 2×2 block.

After the rework the bake authors at 960×540 directly. A bake painter may keep
its own 480×270 authoring coordinates, but it must multiply before it writes a
pixel, not after it finishes.

This is design OQ-4.

### R9 — The extraction boundary

| System 20 owns | System 21 owns |
|---|---|
| The registry and its validation | The sort, the buffer and the passes |
| The bake API and the two backends' selection | `_blit_at`, the flip transform, rounding |
| Loading vendored sprites, required and optional | Reading the background texture as one input |
| The prop table and `prop_index` | Rank lookup from the GDD R8 table |

Neither file imports the other's internals. System 21 reads the registry
through `anchor_of()` and nothing else.

### R10 — The rework is a pure refactor

`systems-index.md:416` requires it: the test suite passes before and after, with
no behaviour change. The suite is the proof, and the world must render
identically.

**Proof order.** Each step leaves the suite green before the next begins:

1. Move the anchor table into the registry, in simulation units, so the values
   are unchanged.
2. Convert to render-pixel integers under F2. Assert every converted value
   against a hand-written table.
3. Add `role`, `occludes` and `prop_index`, with defaults that reproduce today's
   behaviour.
4. Add `validate_all()`, and fix every failure it reports.
5. Move the world assembly out of `art_builder.gd` behind the bake API.
6. Re-bake the background at 960×540 and compare the screenshot.

**A parse check is not a run.** Step 6 compares a retained screenshot, not a
green tick.

### R11 — Content is not in scope

Systems 27, 28, 29 and 30 own the art content. This system moves code and fixes
units. A new sprite, a new prop or a new colour is another system's story.

Art bible §8 (Asset Standards) is `[To be designed]`. This GDD does not need it:
the file naming and the import settings are fixed by ADR-0002, and the remaining
standards are content rules.

## Formulas

**F1 — The ×2 rule.**

```
render_size = Vector2i(2 * sim_w, 2 * sim_h)
```

Every vendored sprite is authored at 2× its simulation size, for the 960×540
surface. `RENDER_SCALE = 2`.

**F2 — Anchor conversion.**

```
anchor_render = Vector2i(2 * sim_anchor.x, 2 * sim_anchor.y)
```

Applied to `TOWER_ANCHORS` and `ROWAN_ANCHOR`, which are simulation units today.
`ROWAN_ANCHOR` is already in native 2× pixels, so it is copied, not doubled —
`art_library.gd:19` says so, and the migration table in ADR-0002 treats it that
way.

| Sprite | Sim anchor today | Render anchor | Size (render px) |
|---|---|---|---|
| `tower_arrow` | `(32, 78)` | `(64, 156)` | 128×192 |
| `tower_bramble` | `(32, 44)` | `(64, 88)` | 128×128 |
| `tower_brazier` | `(32, 68)` | `(64, 136)` | 128×176 |
| Rowan | `(24, 52)` native 2× | `(24, 52)` | 48×56 |
| Dog | inline `(-10, -24)` | `(20, 48)` | 40×48 |
| Crawler spider | `_blit_scaled` | `(12, 20)` | 24×20 |
| Widow | `_blit_scaled` | `(24, 40)` | 48×40 |
| Rabbit | inline `(-4, -8)` | **`(9, 16)`** | 18×16 |

**F3 — The rabbit is the one exception.** The rule gives `(8, 16)` for an 18×16
texture. The measured opaque centre is 8.5, so the anchor is `(9, 16)`. A
half-pixel anchor is impossible, and `(9, 16)` is the nearest integer that keeps
the flip symmetric for an 18-wide texture. ADR-0002 records the measurement.

**F4 — `prop_index` assignment.**

```
prop_index = the count of PROP records that precede this record in table order
```

0-based. Assigned once, at load. The registry is fixed at load, so the value
holds for the run. Two unrelated kinds may share an `id` value; system 21
compares `rank` before `id`.

**F5 — Bake offset.**

```
offset = Vector2(-ox, -oy)
```

The bake painter draws in its own space, and the returned offset places it so
`(ox, oy)` lands on the requested ground point.

## Edge Cases

- **Symmetric anchor on an odd width.** Rejected at load. `x = w/2` has no
  integer solution, so the flip cannot be exact.
- **Anchor at the texture edge.** `x = w` is legal. The anchor is a length.
- **A required sequence is missing.** `_seq()` asserts. The build stops.
- **A required sequence has a gap.** `_seq()` returns a short array. The count
  assert in `ArtLibrary._ready()` catches it.
- **An optional sequence is missing.** `_seq_optional()` returns empty. No error.
- **A sprite is drawn with no record.** `push_error`, and the sprite is skipped.
  It never draws at `0,0` or at a default anchor.
- **A `PROP` with `occludes = false`.** It bakes into the background and never
  sorts. Its `prop_index` is assigned and unused.
- **Two records share a sprite id.** The table cannot hold both. Load rejects
  the second.
- **The background bakes at the wrong scale.** The composed surface is 2× too
  large or every detail is 2× too coarse. AC-7 catches both.
- **A bake paints outside its `w`×`h` box.** `PixelSurface` clips. The record's
  `size` is the authority, not the paint.

## Dependencies

| Direction | System | What crosses the boundary |
|---|---|---|
| Depends on | 2 Palette | Colour names for the bake |
| Depends on | 4 Game Data | Tower, enemy and prop data the bake reads |
| Depended on by | 21 World Renderer | `anchor_of()`, the registry, the background texture |
| Depended on by | 27 Native-2× Prop Pipeline | The registry schema and the import rule |
| Depended on by | 28 World Assembly | The bake API and the prop table |
| Depended on by | 29 Camp Art Set | The bake API |
| Depended on by | 30 Ground & Decals | The bake API and the background bake |

**Bidirectional check.** `world-renderer.md` R10–R15 state the same contract
from the consumer side. Systems 27, 28, 29 and 30 have no GDD yet, so their
half of this table is unverified. Each must name system 20 when it is designed.

## Acceptance Criteria

- **AC-1** — **BLOCKING** (Logic) — `anchor_of(id)` returns a `Vector2i` for
  every record, and the registry is the only anchor table in `scripts/`.
  *Verify*: `tests/unit/sprite_library/registry_test.gd` asserts every id, and a
  parse scan finds no second `ANCHORS` constant.

- **AC-2** — **BLOCKING** (Logic) — Every anchor is a `Vector2i` in
  `[0, w] × [0, h]`, and every `size` equals its loaded texture.
  *Verify*: `validate_all()` over the full table returns an empty failure list.

- **AC-3** — **BLOCKING** (Logic) — A symmetric anchor on an odd-width texture
  is rejected, and an `x = w` anchor is accepted.
  *Verify*: two fixtures, one per case.

- **AC-4** — **BLOCKING** (Logic) — Every `PROP` record has a distinct
  `prop_index` in `[0, n)`, and every `ACTOR` record has `-1`.
  *Verify*: `prop_index_test.gd` asserts the set and the count.

- **AC-5** — **BLOCKING** (Integration) — `art_builder.gd` contains no `_draw`
  and no reference to `WorldView`; `world_view.gd` contains no bake.
  *Verify*: a parse scan over both files for the forbidden symbols.

- **AC-6** — **BLOCKING** (Logic) — The suite passes before and after the
  refactor with the same check count and zero failures.
  *Verify*: `./run.sh --headless res://tests/test_runner.tscn`, 952 checks.

- **AC-7** — **BLOCKING** (Logic) — The background bake authors at 960×540, and
  no `scale()` call runs on the composed surface.
  *Verify*: the bake returns a 960×540 surface, and a parse scan finds no
  `scale(` in the world bake path.

- **AC-8** — **BLOCKING** (Visual) — The world renders pixel-identically before
  and after the refactor.
  *Verify*: retained before and after screenshots in
  `production/qa/evidence/sprite-library-<run-date>.png`, compared, with lead
  sign-off.

## Cross-References

- `docs/architecture/adr-0002-native-2x-registry-and-anchors.md` — the record
  schema, the anchor unit and the validation rules
- `docs/architecture/adr-0001-depth-sort-key.md` — consumes `rank` and
  `prop_index`
- `design/gdd/world-renderer.md` — R2, R8, R10–R15, F2–F3, AC-6, AC-7a, AC-7b
- `docs/architecture/architecture.md` — Module Ownership rows for systems 20
  and 21
- `design/gdd/systems-index.md` — system 20 at `:90`; the pure-refactor rule at
  `:416`
- Open questions this GDD closes: design OQ-4 (background bake scale), OQ-5
  (prop table owner)
