# ADR-0002: Native-2× Sprite Registry and Anchor Table

## Status

Accepted

> **Who may move this to `Accepted`: the user, or `technical-director` on the
> user's explicit confirmation. No other agent, and no skill on its own.**

## Date

2026-11-11

## Last Verified

2026-11-11

## Revision

2026-11-11 — amended for the World Renderer GDD's canopy cut. The user removed
the canopy split on 2026-11-11 (`world-renderer.md:9`, OQ-12). Old R16–R19 and
R23 are deleted, old R20–R22 became R16–R18, and old R24–R25 became R19–R20.

This amendment makes four changes:

- The `CROWN` and `FRINGE` roles are removed, with the passes that consumed them.
  R2 is now three passes, not six.
- The 6-pixel fringe rise bound is removed. R23 owned it and no longer exists.
- `role` is redefined as `ACTOR | PROP`. It now separates a record that is always
  sorted from one whose placement follows `occludes`.
- Every requirement citation moves to the renumbered GDD.

Anchor values do not change. Every value in the migration table still holds.
OQ-13 is resolved by ADR-0004: the KO dog no longer rotates, so this registry
models no rotation because nothing rotates. This amendment resolves OQ-12,
because the split it asked about is gone.

2026-11-11 — corrections from `/architecture-review`, and one decision added:

- **`prop_index` is added to `SpriteRecord`.** GDD R9 gives a `prop` its registry
  index as identity, and ADR-0001's sort needs it, but this registry defined no
  index. The prop table is now named as the registry's `PROP` rows, which settles
  GDD OQ-5. This closes the one blocking cross-ADR gap the review found.
- `VR11` was cited and does not exist. The GDD has VR1–VR6; the claim is VR5.
- `AC-7` was cited. The GDD has AC-7a and AC-7b.
- The dog offset cited `world_view.gd:109`, which is the tower blit. It is `:212`.
- The integer stretch scale cited `project.godot:33`, which is the stretch mode.
  It is `:35`.
- The `Blocks` row cited `architecture.md:622`, which is OQ-6 and belongs to
  ADR-0001. It now cites `:558`, this ADR's own row.

## Decision Makers

User (project owner). Claude Code (drafting). `/architecture-review` under
`technical-director` reviewed the draft on 2026-11-11; its verdict was FAIL for
coverage, which reflects the ADRs not yet written, not this document's
correctness. **No engine-specialist review has run, and no receipt records one.**
The Engine Compatibility section below is a reference-document audit, not a
specialist validation.

## Summary

Two anchor units coexist in the build and one lookup falls back silently, so a
wrong offset is a one-line defect with no owner. This ADR fixes one registry of
integer render-pixel anchors. It measures each anchor from the texture's left and
top edges. It validates every record at load, in debug and in release. It tags
each record as an actor or a prop, so no draw reads a sprite id to learn a kind.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (`4.7.stable`, probed 2026-11-11) |
| **Domain** | Rendering |
| **Layer** | Foundation |
| **Knowledge Risk** | HIGH — 4.5, 4.6 and 4.7 are post-LLM-cutoff (`docs/engine-reference/godot/VERSION.md`) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `modules/rendering.md`, `breaking-changes.md`, `deprecated-apis.md` |
| **Post-Cutoff APIs Used** | None. The flip transform is already in the build at `world_view.gd:399–402`. |
| **Verification Required** | Confirm the import parameters on a fresh checkout, and confirm that a 1:1 blit at integer positions stays crisp. |

Facts with no source in the pinned reference:

- `NOT SOURCEABLE — implicit `Vector2i` → `Vector2` conversion in built-in
  method arguments`. Convert explicitly at the blit boundary. Do not rely on it.
- `NOT SOURCEABLE — `assert()` in release builds`. Treat `assert()` as
  debug-only. This ADR makes `push_error` the enforcement path.
- `NOT SOURCEABLE — `snap_2d_vertices_to_pixel` on `draw_texture` rects`. The
  manual round stays the rule.

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None. |
| **Enables** | ADR-0001 — its F3 invariant (the dog's protected rect equals its blit rect) needs the dog anchor `(20, 48)` from this registry. |
| **Blocks** | Epic — System 21 World Renderer (v1.6). Systems 27, 28 and 30 builds (`architecture.md:558`, this ADR's own registry row; GDD OQ-4 and OQ-8). `architecture.md:622` is OQ-6 and belongs to ADR-0001, not to this one. |
| **Ordering Note** | Accept this ADR before ADR-0001, because ADR-0001 depends on it. Deciding the contract before system 20's GDD exists is deliberate: an ADR fixes the interface, and system 20's GDD is then written against a settled contract. |

## Context

### Problem Statement

Vendored art loads at native 2× into a 960×540 render space, and procedural art is
painted in 480×270 simulation coordinates. One wrong anchor, or one texture on the
wrong path, is a 2× upscale or a half-width offset. Neither has a single owner
today, and neither fails loudly.

### Current State

- `assets/sprites/` is authored at native 2× (`art_library.gd:2–4`) and draws 1:1.
- `TOWER_ANCHORS` (`art_library.gd:12–16`) is read as **simulation units** at
  `world_view.gd:108`. `ROWAN_ANCHOR` (`:19`) is **render pixels**, divided by
  `RENDER_SCALE` at the call site (`world_view.gd:256`). Two units, one table.
- `world_view.gd:127` falls back silently to `Vector2(32, 64)` for an unknown
  tower type.
- The dog, the rabbit and the spider carry inline offsets at `world_view.gd:175`,
  `:195` and `:349–352`. No record states a texture's size, its role or whether it
  occludes.
- Procedural props are authored at 480×270 and then scaled by `RENDER_SCALE`
  (`art_builder.gd:905–912`). Art bible §3 forbids the upscale (GDD OQ-4).
- The registry shape is fixed here, but system 20 has no GDD (GDD OQ-3, OQ-5).

### Constraints

- Godot 4.7 with the GL Compatibility renderer.
- `project.godot:46` sets `default_texture_filter=0` (nearest). `:47–48` snap 2D
  transforms and vertices to pixel. `:35` sets the integer stretch scale; `:33` is
  the stretch mode and does not.
- Art bible §3: no interpolation, no upscale.

### Requirements

- One anchor unit, and one owner for the table.
- Integer anchors, so a blit lands on a whole pixel.
- A failure must be loud, in debug and in release.
- The registry must separate an actor from a prop by data, so no draw matches on
  a sprite id.
- The dog record must hold `anchor.x = w/2` and `anchor.y = h`, because GDD F3
  derives its protected rect from the anchor.

## Decision

**One registry, in system 20's Foundation half, keyed by sprite id.**

**The anchor unit is the render pixel, and an anchor is a pixel count.** It counts
from the texture's left edge to the anchor, and from the top edge down. It is a
length, not a pixel index, so `x = w` is legal and means "the right edge".

**Each record carries five fields.**

```gdscript
## One row of the sprite registry. System 20 owns the table.
class SpriteRecord:
    enum Role { ACTOR, PROP }

    var anchor: Vector2i      ## pixel count from the texture's left/top edges
    var size: Vector2i        ## authoring-time promise, asserted against the texture
    var role: Role = Role.PROP
    var occludes: bool = false
    var prop_index: int = -1  ## rank-2 identity for GDD R9. -1 for an ACTOR
```

`role` says what a record is. An `ACTOR` record — the dog, a spider, Rowan, a
tower — is always drawn in the sorted pass (GDD R2, pass 3). A `PROP` record
follows its `occludes` flag. **`role` is never inferred from the sprite id.** A
prefix test is the name matching this ADR forbids, and a sprite added without a
record would silently take the wrong branch.

`occludes` is the prop table's flag for GDD R8's rank 2. A `PROP` record with
`occludes: true` becomes a sorted `prop` entry. A `PROP` record with
`occludes: false` is painted into the background bake (GDD `:223`). Both the
background bake and the sort list read this one table, so a prop can never draw
twice or skip.

**The prop table is the registry's `PROP` rows. There is no second table.** That
settles GDD OQ-5, which left the table unowned. System 20 owns both tables,
because a prop that is not a sprite is not a prop this pass can draw.

`prop_index` is the rank-2 identity that GDD R9 and ADR-0001's sort require. It
is a 0-based position among the `PROP` records, in table order, assigned once at
load. An `ACTOR` record keeps `-1`. The registry is fixed at load, so the index
holds for the life of the run. A prop id may equal a node id or a pad id; ADR-0001
separates them on `rank` before it reads `id`.

**Vendored art draws 1:1 at native 2×.** No draw call scales it, and no blit
passes through the painter that `_draw()` scales by `RENDER_SCALE`
(`world_view.gd:23–24`). Procedural props are **baked at 960×540**, never authored
at 480×270 and then scaled.

### Architecture Diagram

```text
assets/sprites/<dir>/*.png        tools/aseprite/*.lua
        |                                  |
        | 1:1, no scaling                  | bake at 960x540
        v                                  v
  SpriteRecord registry  -------------> PixelSurface (bake)
  (anchor, size, role, occludes, prop_index) |
        |                                    v
        +--------------> WorldView._draw() <-- CanvasPainter (draw)
                              |
                              +-- _blit_at(tex, x, y, anchor, flip, alpha)
```

### Key Interfaces

```gdscript
## The anchor for `sprite_id`, in render pixels. `push_error` and skip in release;
## assert in debug.
static func anchor_of(sprite_id: String) -> Vector2i

## Validates every record in the registry. Runs at load, in debug and in release.
static func validate_all() -> void

## The one texture helper. `x` and `y` are simulation units; `anchor` is render px.
func _blit_at(tex: Texture2D, x: float, y: float,
        anchor: Vector2i, flip: bool, alpha: float) -> void
```

### The blit

```text
cx = RENDER_SCALE * x            cy = RENDER_SCALE * y
blit_left = flip ? cx + anchor.x - w   :  cx - anchor.x
blit_top  = cy - anchor.y
```

**Round `cx` and `cy` once, then subtract the integer anchor.** That is what the
build does today (`world_view.gd:397–398`), and with an integer anchor
`round(cx) - a.x` equals `round(cx - a.x)`. Never round an intermediate value
twice. This is GDD R14a's single round: `blit_left` and `blit_top` are that same
operation, named from the other side.

**Flip is a mirroring transform, not a moved rectangle.** The formula above
places the mirrored rect; on its own it draws unmirrored art. Mirror with the
transform the build already uses:

```gdscript
draw_set_transform(Vector2(blit_left + w, blit_top), 0.0, Vector2(-1, 1))
draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, alpha))
draw_set_transform(Vector2.ZERO)
```

`blit_left + w` is an integer after the single round, so mirroring adds no blur.

### Validation, in debug and in release

`validate_all()` runs on every build. It calls `push_error` and takes the release
action below. `assert()` is an addition in debug, never the only check, because
`assert()` may be stripped from an export.

| Condition | Debug | Release |
|---|---|---|
| `anchor.x` outside `[0, w]`, or `anchor.y` outside `[0, h]` | assert | skip the sprite, `push_error` |
| `size` differs from the loaded texture size | assert | skip the sprite, `push_error` |
| `anchor.x == w/2` and `w` is odd | assert | skip the sprite, `push_error` |
| A required sprite has no record | assert | skip the sprite, `push_error` |
| An optional sprite has no texture | no assert | return empty; the caller draws procedural art |

The last two rows follow `architecture.md:478` (TR-20-001): required art asserts,
optional art returns empty. Rowan's frames load through `_seq_optional`
(`art_library.gd:165–172`), so a missing Rowan texture is legal and must not
assert an anchor.

**A symmetric anchor requires an even width.** `anchor.x == w/2` is legal only for
an even `w`. Exact mirroring on an odd width needs a half-integer anchor, which
the integer rule forbids, so a flip would shift the sprite 1 pixel. Every
symmetric sprite in the build is even-width: dog 40, spider 24, Widow 48, Rowan
48 (measured 2026-11-11).

**The dog record asserts `anchor.x == w/2` and `anchor.y == h` at load.** That is
what makes GDD F3's protected rect equal its blit rect.

### The migration table

An existing **simulation-unit** anchor is **multiplied by `RENDER_SCALE`**. It is
never relabelled. A relabel moves every tower half its width sideways.

| Sprite | Size (render px) | Today | Anchor (render px) |
|---|---|---|---|
| `tower_arrow` | 128×192 | sim `(32, 78)` at `:108` | `(64, 156)` |
| `tower_bramble` | 128×128 | sim `(32, 44)` at `:108` | `(64, 88)` |
| `tower_brazier` | 128×176 | sim `(32, 68)` at `:108` | `(64, 136)` |
| Rowan | 48×56 | render `(24, 52)`, `÷2` at `:256` | `(24, 52)` |
| Dog | 40×48 | inline sim `(-10, -24)` at `:212` | `(20, 48)` |
| Crawler spider | 24×20 | `_blit_scaled` at `:350` | `(12, 20)` |
| Widow | 48×40 | `_blit_scaled` at `:352` | `(24, 40)` |
| Rabbit | 18×16 | inline sim `(-4, -8)` at `:175` | **`(9, 16)`** |

**The rabbit is a deliberate exception to the ×2 rule.** The rule gives `(8, 16)`.
Measured with Godot 4.7 on 2026-11-11, `rabbit/idle_0.png` has opaque columns
1–16, so its content centre is at `x = 8.5`. With anchor `x = 8` the flipped blit
starts at `cx - 10` and the unflipped at `cx - 8`, so the sprite jumps 2 pixels
every time it turns (`world_view.gd:175` flips on `c.vx < 0.0`). Anchor `x = 9`
equals `w/2`, so both branches start at `cx - 9` and the sprite holds still. The
cost is a constant 1-pixel offset, which is invisible.

### Asset import rule

Sprites must import with `compress/mode=0`, `mipmaps/generate=false` and
`process/fix_alpha_border=true`. All three are `[params]` keys, verified in
`assets/sprites/tower_brazier/lv1_3.png.import`.

`vram_texture=false` is also required, but it is not a settable `[params]` key. It
sits in the file's `metadata` block. State it as an expected value, not as a
parameter to set.

A mipmap or a VRAM-compressed texture changes both filtering and `get_image()`
behaviour, so this is an asset rule and not a preference.

### Implementation Guidelines

- An anchor **must** be an integer pixel count in render pixels. A record **must
  never** hold a simulation-unit anchor.
- `_blit_at` **must** be the only texture-drawing helper. `_blit` and
  `_blit_scaled` **must** be deleted (GDD R14).
- A texture blit **must never** pass through the `RENDER_SCALE`-scaled painter.
- A missing or invalid anchor **must** fail loudly. It **must never** fall back to
  a default such as `Vector2(32, 64)` (GDD R15).
- A `Vector2i` anchor **must** be converted to `Vector2` explicitly at the draw
  call. The implicit conversion is unverified.
- Size **must** be asserted with `Texture2D.get_width()` and `get_height()`.
  `get_image()` **must never** run per sprite at load.
- Rounding **must** happen once, at `cx` and `cy`. No intermediate value is
  rounded.
- A record's `role` **must** be stated in the table. It **must never** be derived
  from the sprite id.
- A `PROP` record with `occludes: true` **must** enter the sorted pass at rank 2.
  A `PROP` record with `occludes: false` **must** be baked into the background and
  **must never** also enter the sorted pass (GDD `:223`).
- An `ACTOR` record **must** enter the sorted pass. It **must never** be baked
  into the background.
- Procedural props **must** be baked at 960×540 (`art_builder.gd:905–912` is the
  violation site).

### Out of scope, stated so it is not missed

The dog's KO path used a 90-degree rotation and a hardcoded `Vector2(-20, -48)`
(`world_view.gd`). **Superseded 2026-11-19 by ADR-0004:** the KO pose is now
upright `ko_*` art at the shared `(20,48)` anchor through `_blit_at`, so the
registry models no rotation because nothing rotates.

## Alternatives Considered

### Alternative 1: Keep per-call-site constants

- **Description**: Leave `TOWER_ANCHORS`, `ROWAN_ANCHOR` and the inline offsets
  where they are.
- **Pros**: No work. No migration risk.
- **Cons**: It is the defect. Two units coexist, one lookup falls back silently,
  and no record carries size, role or occlusion.
- **Estimated Effort**: Zero.
- **Rejection Reason**: It is the current state, and the current state is the
  problem.

### Alternative 2: Normalised UV fractions

- **Description**: Store each anchor as a fraction of the texture's width and
  height.
- **Pros**: Resolution-independent. A texture re-export at another scale keeps the
  anchor.
- **Cons**: Floats need per-draw rounding, and this ADR forbids rounding an
  intermediate value. A texture-size change silently moves the anchor instead of
  failing. GDD R11 fixes integers.
- **Estimated Effort**: The same.
- **Rejection Reason**: It trades an exact integer for a float that must be
  rounded, and it hides the failure that the integer rule catches.

### Alternative 3: Anchor as a pixel index

- **Description**: Store the index of the pixel that sits under the ground point.
- **Pros**: Names the concept directly.
- **Cons**: Off by one at `x = w`, and ambiguous at a zero-width edge. GDD AC-6
  requires `x = w` to be legal.
- **Estimated Effort**: The same.
- **Rejection Reason**: The blit formula needs a length, not an index.

## Consequences

### Positive

- One unit and one owner for every anchor.
- A bad record fails at load, in release as well as in debug.
- One place to read a sprite's ground point, its size, its role and its occlusion.
- A prop's placement is data, so the background bake and the sort read one table
  and cannot disagree.

### Negative

- Every sprite needs a record, and three call sites change unit.
- The registry must stay in step with `tools/aseprite/build.sh`. A sprite added
  without a record fails at load.
- The rabbit's anchor departs from the ×2 rule, so the rule has one recorded
  exception.

### Neutral

- `size` duplicates `Texture2D.get_size()`. It is kept as an authoring-time
  promise, and the load assert is what makes the duplication useful.

## Risks

- **A record is relabelled rather than multiplied.** Every tower sits half its
  width off. Mitigation: the migration rule and the table above.
- **A sprite's record drifts from the art.** Mitigation: the `size` assert.
- **Someone draws a vendored sprite through the scaled painter.** It doubles.
  Mitigation: the must-never guideline and a review of `_draw()`.
- **`assert()` is stripped from the export, leaving no enforcement.** Mitigation:
  `push_error` is the enforcement path, and the release action is defined per
  failure.
- **Opaque bounds are wanted later and have no producer.** Mitigation: this ADR
  does not add the field. It has no runtime consumer today, and
  `tools/aseprite/build.sh` already reads the project, so it can emit bounds when
  a consumer exists.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `world-renderer.md` | R10: one helper, anchor in render pixels | `_blit_at` and the integer anchor unit |
| `world-renderer.md` | R11: one table, one unit, integers, fail loud | The registry, the validation table and the ×2 migration rule |
| `world-renderer.md` | R12: flipping mirrors about the anchor | The mirroring transform |
| `world-renderer.md` | R14: `_blit` and `_blit_scaled` deleted | A must-delete guideline, with the migrated offsets |
| `world-renderer.md` | R15: a missing anchor fails loud | The validation table |
| `world-renderer.md` | R13: vendored art draws 1:1, procedural art keeps the painter | The native-2× rule and the 960×540 bake requirement |
| `world-renderer.md` | R2, R8: the three passes, and the `prop` entry at rank 2 | The `role` and `occludes` fields |
| `world-renderer.md` | F2, F3, AC-6, AC-7a, AC-7b | The blit formula and the dog record invariant |
| `world-renderer.md` | VR5: no filtered sampling | The import rule |
| `architecture.md` | TR-20-001: required art asserts, optional art returns empty | Two rows of the validation table |

## Performance Implications

- **CPU**: Load-time validation only. No per-frame cost.
- **Memory**: One small record per sprite. Negligible.
- **Load Time**: One `get_width()` and one `get_height()` per sprite. No
  `get_image()` call, so no per-sprite pixel copy.
- **Network**: Not applicable.

## Migration Plan

1. Add `SpriteRecord` and the registry to system 20's Foundation half.
2. Enter every record from the migration table.
3. Add `validate_all()` and call it at load.
4. Replace the three call-site units with the registry.
5. Replace `_blit` and `_blit_scaled` with `_blit_at`, and delete both.
6. Change the procedural prop bake from 480×270 to 960×540 in system 30.
7. Replace the silent fallback at `world_view.gd:127` with `anchor_of()`'s assert.

**Rollback plan**: restore the per-call-site constants and the two blit helpers.
The registry is data and owns no run state, so no save file changes.

## Correction list

This amendment corrects two factual errors in the revised GDD. Both are written
in the same pass as this ADR.

| File | Line | Correction |
|---|---|---|
| `design/gdd/world-renderer.md` | 270 | rabbit texture size reads `18×32`. The file is `18×16`, the measured size. The `(9, 16)` anchor depends on `h = 16`. |
| `design/gdd/world-renderer.md` | 563 (AC-6) | reads "a symmetric anchor sits at `floor(w/2)` on an odd-width texture". An odd-width symmetric anchor is **rejected**, which is what `:362` and `:439` already say. |

**OQ-12 is resolved by this amendment.** The GDD records it as a conflict between
the canopy cut and this ADR. The cut stands, and the roles that served it are
gone. No further GDD edit is needed for OQ-12.

## Validation Criteria

- AC-6: every anchor is an integer pixel count in `[0, w] × [0, h]`, and a bad
  anchor fails its load check in both debug and release.
- AC-7: `WorldView` defines no `_blit` and no `_blit_scaled`, and the dog's rect at
  `(240, 200)` is `(460, 352, 40, 48)`, equal to its F3 protected rect.
- A `PROP` record with `occludes: false` is absent from the sorted pass and present
  in the background bake. The same prop never appears in both.
- A missing Rowan texture draws procedural art and does not fail.
- A rabbit at `(240, 200)` keeps its left edge at `cx - 9` when it flips.

## Related

- ADR-0001: depth sort key. This ADR enables it.
- `design/gdd/world-renderer.md` — R2, R8, R10–R15, F2–F3, AC-6, AC-7a, AC-7b, VR5
- `design/art/art-bible.md` §3 — no interpolation, no upscale
- `scripts/autoload/art_library.gd:12–19` — the two tables this ADR replaces
- `scripts/ui/world_view.gd:395–419` — the two helpers this ADR deletes
- `scripts/art/art_builder.gd:905–912` — the 2× upscale this ADR forbids
