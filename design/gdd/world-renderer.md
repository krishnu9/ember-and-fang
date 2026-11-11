# World Renderer

> **Status**: In Design
> **Author**: Claude Code + user
> **Last Updated**: 2026-11-11
> **Last Verified**: 2026-11-11
> **Implements Pillar**: Pillar 1 — Readable night pressure (primary); Pillar 3 — Two hands, two builds; Pillar 4 — A loss costs the cycle, not the build
> **Creative Director Review (CD-GDD-ALIGN)**: CONCERNS (accepted) 2026-11-11
> **Revision**: 2026-11-11 — resolves `design/gdd/reviews/world-renderer-review-log.md` (MAJOR REVISION NEEDED). The canopy split is cut: old R16–R19 and R23, old F4, and old RC1–RC6 are removed. Old R20–R22 became R16–R18. Old R24–R25 became R19–R20. Health bars leave this node. **Two Proposed ADRs conflict with parts of this revision; see OQ-12 and OQ-13.**

## Summary

World Renderer paints the world layer every frame: the baked 960×540 background, the pad footprints, and one entry per visible world object, back to front. It is the only path from world state to world pixels, except the health bars (R16). The v1.6 rework replaces the `y`-only sort with the total order `(y, rank, x, id)`, adds the `prop` kind, and deletes the `_blit_scaled` upscale path.

> **Quick reference** — Layer: `Presentation` · Priority: `MVP` · Key deps: `World Layout (1)`, `Sprite Library & Art Builder (20)`

## Overview

The World Renderer is the game's only draw path for the world. Each frame it reads game state and paints, in back-to-front order: the baked background, the ground under each built tower, then one entry per visible world object. Each entry carries `y`, `rank`, `x` and `id`. The list sorts into a total order, and each entry draws itself once.

The system owns no state. It reads `Game` and writes pixels. That makes it cheap to test and dangerous to change: a wrong order is visible at once, and a duplicated draw costs frame time with no symptom.

The current build sorts on `y` alone (`world_view.gd:62`). That order is enough while every object is an upright sprite standing on the ground. It stops being enough in v1.6. The world gains ground decals and multi-part vegetation. Two items at the same `y` then order arbitrarily, and the frame flickers between runs. The rework adds three more keys: a kind rank, then `x`, then a stable identity.

The rework also removes the one case a `y`-only sort can never express: foliage that hangs over an actor at the actor's own `y`. A plant is now one `prop` texture with one anchor, so its base `y` decides its depth like every other object. No plant can draw in front of an actor standing behind it, and no plant needs a per-frame guard to stay off the player.

The system is also where the two art conventions meet. Procedural art is painted in 480×270 simulation coordinates through a painter multiplied by `RENDER_SCALE`. Vendored art is a native 2× texture drawn 1:1. Both must land on one 960×540 pixel grid. The rework keeps both paths and makes the seam explicit, because a prop on the wrong path is a 2× upscale, and art bible §3 forbids it.

The player feels one thing: depth. The dog stands in front of the spider behind him and behind the tree in front of him, at every frame, without the player thinking about it. Pillar 1 depends on that — a night the player cannot read is a failed night, however good it looks.

## Detailed Design

### Core Rules

#### Passes

**R1 — One draw path.** `WorldView._draw()` is the only place world geometry reaches the screen. The system reads `Game` and writes pixels. It never mutates game state. The health bars are the one exception: they draw in `HealthBars` (R16).

**R2 — Three fixed passes.** Each frame runs these passes, in this order:

| # | Pass | Content |
|---|---|---|
| 1 | Background | `game.world.bg`, one 960×540 texture, drawn unscaled at origin |
| 2 | Ground | Pad footprints, and nothing else |
| 3 | Sorted objects | Every entity with a silhouette, in sort order |

The overlay pass left this node in R16. A pass with no items draws nothing and costs no sort.

**R3 — The background is one texture.** `game.world.bg` draws at `Vector2.ZERO` with no transform. It is the only draw call that does not pass through `CanvasPainter` or `_blit_at`.

**R4 — The ground pass carries no silhouette.** Baked decals — clearing earth, paths, stones, grass, camp detail, treeline floor — already sit inside the background texture. The ground pass carries one runtime mark: the pad footprint. **A ground mark never enters the sorted pass.** A mark has no vertical extent, so a `y` key would place it above an actor standing in front of it.

The enemy web telegraph is **not** a ground mark. It draws inside the enemy's own sorted entry, at the caster's `y` (`world_view.gd:323–330`), so it sorts above the ground pass and below every actor in front of the caster. Its `y` is real, and this rule does not move it.

The build markers and the tutorial marker live in `fx_view.gd`, above the night mask. The gather ring does not: it draws at `world_view.gd:70`, inside the node's own sorted entry, so the mask darkens it. That is recorded as an open question, not a rule here.

#### The sort

**R5 — Every sorted entry carries four keys.** `y`, `rank`, `x`, `id`.

**R6 — The comparator is a total order.** The keys compare in that order, each with strict `<`. `y` and `x` are simulation units, ascending. `rank` is the integer from R8. `id` is the per-kind identity from R9. The comparator is a **named static function** named `depth_before`, not an anonymous lambda, so a unit test calls it directly. A `<=` comparison is a defect: it breaks the ordering contract. ADR-0001 fixes this comparison.

`Array.sort_custom` is not stable, and both source arrays compact, so a tie on the first three keys resolves arbitrarily between frames without the fourth.

**R7 — `rank` is stored, not looked up.** Each item stores its rank as an integer when the list is built. The comparator compares integers and never reads the `kind` string or performs a dictionary lookup.

**R8 — The rank table.** Lower rank draws first at an equal `y`.

| Rank | Kind | Why this rank, at an equal `y` |
|---|---|---|
| 0 | `pickup` | Ground contact. Drawn under a prop and under every actor. |
| 1 | `node` | The gather target stays findable at an equal `y`. |
| 2 | `prop` | A baked occluder. Drawn over pickups and nodes, under every actor. |
| 3 | `critter` | Small life reads over a prop edge. |
| 4 | `tent` | The largest backdrop mass. |
| 5 | `tower` | Built geometry. |
| 6 | `fire` | The warm hero. Built geometry never hides it at an equal `y`. |
| 7 | `rowan` | Actor. |
| 8 | `enemy` | A threat never hides behind the NPC at an equal `y`. |
| 9 | `dog` | The player avatar is never hidden among actors at an equal `y`. |

`rank` decides **only** when `y` ties. It is a tie-break, not a guarantee: a prop with a lower `y` than the dog draws behind him, and a prop with a higher `y` draws in front, whatever the rank. The canopy left the sort entirely — it is now a `prop` — so no entry has a reason to sit outside this table.

**Rank 9 serves Pillar 3.** The dog's silhouette stays in front of every other actor at an equal `y`, so the player reads his own build.

**R9 — Every entity appears exactly once, with one per-kind id.** `id` is local to its kind. Uniqueness is scoped to the pair `(rank, id)`, because `rank` is compared before `id` and therefore separates two kinds before their ids are read. Ids are assigned at **entity creation**, never at list build. This is the single contract; ADR-0001 fixes it.

| Kind | Rank | `id` | Stable because |
|---|---|---|---|
| `pickup` | 0 | `Game.alloc_pickup_uid()`, a monotonic counter starting at 1 | **To add.** Not stable today |
| `node` | 1 | Index in `world.nodes` | Nodes are never removed |
| `prop` | 2 | Index in system 20's prop registry | The registry is fixed at load |
| `critter` | 3 | Index in `world.critters` | Fixed spawn list |
| `tent` | 4 | `-1` | One tent |
| `tower` | 5 | Pad index | Pads are never removed |
| `fire` | 6 | `-2` | One fire |
| `rowan` | 7 | `-3` | One Rowan |
| `enemy` | 8 | `Enemy.uid` (`enemy.gd:5–7`, `_next_uid`) | Starts at 1, only increases |
| `dog` | 9 | `-4` | One dog |

**The reserved negative constants are safe** because `Enemy._next_uid` starts at 1 and only increases. No entity uid reaches a negative value.

**Why `(rank, id)` and not a global id.** A frame with node 0, pad 0 and critter 0 occurs in normal play. A kind-tagged id would also work, but the rank already carries the kind and is compared first, so the tag would add a bit budget and an overflow check for no observable gain. The invariant to enforce is `(rank, id)` unique.

**`pickup` is the only kind that needs new code.** Pickups are untyped Dictionaries, appended at `dog.gd:263` and `enemies.gd:454`. `Game` gains one monotonic counter and one accessor, `alloc_pickup_uid() -> int`.

A duplicate entry doubles alpha art: a 0.32 broken-tower body reads as 0.54.

`game.enemies` removes dead entries with `remove_at` (`enemies.gd:345–347`), and `game.pickups` does the same (`game.gd:926`, `:965`). Array position therefore changes when a neighbour dies, which is why the enemy and pickup ids cannot come from array position.

#### Positioning

**R10 — Textures go through one helper.** `_blit_at(tex, x, y, anchor: Vector2i, flip: bool, alpha: float)`. `x` and `y` are unrounded simulation units. `anchor` is a `Vector2i` in **render pixels** that names the point of the texture sitting on the entity's ground coordinate. The `Vector2i` converts to `Vector2` explicitly at the draw call. `_blit_at` handles no rotation.

**The KO dog is the one texture draw that bypasses `_blit_at`.** It needs a 90° turn, and N8 permits it. It draws through `draw_texture` under a `draw_set_transform` at `world_view.gd:195–196`. ADR-0002 records this path as out of scope for the registry. AC-7a names it as the single exemption, so the "every draw uses `_blit_at`" claim stays true.

**R11 — Anchors are one registry, one unit, whole numbers.** The registry lives in system 20 and its accessor is `anchor_of(sprite_id: String) -> Vector2i`. **A non-integer anchor cannot exist**: the return type forbids it. Every anchor is a **pixel count from the texture's left and top edges** to the anchor point — a length, not a pixel index. ADR-0002 fixes this contract.

A registry record carries `anchor`, `size`, `role` and `occludes`. `validate_all()` runs at load and rejects an anchor outside `[0, w] × [0, h]`, a `size` that disagrees with the loaded texture, and a symmetric anchor on an odd width (F2). `assert()` is stripped in a release build, so `validate_all()` calls **`push_error` and skips the sprite**; a debug build asserts first.

Today two units coexist: `TOWER_ANCHORS` is used as simulation units (`world_view.gd:108`), and `ROWAN_ANCHOR` is already in render pixels and is divided by `RENDER_SCALE` at the call site (`world_view.gd:256`). That inconsistency ends with this registry.

**Neither call site is buggy today.** Measured on 2026-11-11: `tower_arrow/lv1_0.png` is 128×192 with opaque bounds x 42–86 (centre 64.0) and y 80–168. Anchor `(32, 78)` read as simulation units lands that art centred on the tower's x. Read as render pixels it would sit 32 render px right of the tower. `rowan/idle_0.png` is 48×56 with opaque bounds x 13–34 (centre 23.5), and `ROWAN_ANCHOR` read as render pixels lands centred with a 1 px foot margin.

**Consequence for the migration:** moving an entry into the registry means **multiplying its simulation-unit value by `RENDER_SCALE`**, never relabelling it. `(32, 78)` in simulation units becomes `(64, 156)` in render pixels. A straight relabel moves every tower half its width sideways.

**R12 — Flipping mirrors about the anchor.** The flipped left edge is `cx + anchor.x - tex.get_width()`. An anchor at `w/2` gives the same result as the unflipped case. The rabbit's implied anchor `(8, 16)` on its 18-wide texture is **not** symmetric, so a flip moves it 1 render pixel. The registry stores `(9, 16)`, and the call site's offset shifts by half a simulation pixel.

**R13 — Procedural art keeps `CanvasPainter`.** The painter is reset and scaled by `RENDER_SCALE` at the top of `_draw()`. Vendored art draws 1:1 at native 2×. Both land on the 960×540 grid. The seam is explicit, and a prop on the wrong path is a 2× upscale.

**R14 — `_blit` and `_blit_scaled` are both deleted.** `_blit_scaled` always receives `scale = 1.0` (`world_view.gd:350`, `:352`), so it adds nothing. Every texture draw becomes one `_blit_at` call, except the KO dog (R10). The full inventory of `world_view.gd`:

| Site | Draw | Today | Anchor in the registry |
|---|---|---|---|
| `:109` | tower frame | `_blit(frames[fi], tower.x − a.x, tower.y − a.y, false, 1.0)`, `a` in simulation units | `(2·a.x, 2·a.y)` → `(64, 156)`, `(64, 88)`, `(64, 136)` |
| `:128` | broken tower frame | same, alpha 0.32, with a `.get(..., Vector2(32, 64))` default | The same anchor, with no default (R15) |
| `:175` | critter rabbit | `_blit(rabbit, roundf(c.x) − 4, py − 8, …)` | `(9, 16)` |
| `:177` | critter white flash | same, alpha 0.7 | `(9, 16)` |
| `:196` | KO dog, direct `draw_texture` under `draw_set_transform`, turned 90°, alpha 0.8 | `Vector2(−20, −48)`, already render pixels | The one exemption (R10) |
| `:207` | dog dash echoes, three trailing images | `_blit(dog_idle, dx − facing·i·5 − 10, y_bob − 24, …)` | `(20, 48)`, with `x − facing·i·5` in simulation units |
| `:212` | dog frame | `(dx − 10, y_bob − 24)` | `(20, 48)` |
| `:214` | dog hurt flash | same, alpha 0.7 | `(20, 48)` |
| `:235` | dog invulnerable blink | same, alpha 0.45 | `(20, 48)` |
| `:257` | Rowan frame | `_blit(frames[fi], r.x − a.x, r.y − a.y, …)`, `a = ROWAN_ANCHOR / 2` | `(24, 52)` |
| `:350` | enemy | `_blit_scaled(tex, e.x, e.y, flip, 1.0, alpha)` | `(12, 20)` for a 24×20 spider; `(w/2, h)` in general |
| `:352` | enemy hit flash | same, alpha 0.75 | The enemy anchor |

That is eleven `_blit` or `_blit_scaled` sites plus one direct `draw_texture` at `:196`. The dog's `(−10, −24)` simulation offset becomes anchor `(20, 48)` on its 40×48 texture.

**R14a — Pre-rounding is deleted.** Six sites round a simulation value before the blit: `:123–124` (broken tower), `:138–139` (lantern), `:168` and `:175` (critter), `:184–185` (dog), `:240–241` (Rowan). `_blit` then rounds again after multiplying by `RENDER_SCALE`. Double rounding is not one round: `x = 240.3` rounds to `240`, then to `480`, while `2 · 240.3 = 480.6` rounds to `481`. F2 rounds **once**, at `blit_left` and `blit_top`, from the unrounded simulation value. A procedural draw that uses the round as a painter `translate` keeps its own rounding, because it does not pass through F2 and N7 still forbids a half-pixel position.

**R15 — A missing anchor fails loud.** `world_view.gd:127` falls back to `Vector2(32, 64)` for an unknown tower type. A silent fallback hides a data defect. `anchor_of()` has no default: a missing record calls `push_error` and skips the sprite (R11), and the fallback is removed.

#### Health bars

**R16 — Health bars leave this node.** Enemy, Widow and tower bars no longer draw in `WorldView._draw()`. They draw in `HealthBars`, a `CanvasItem` placed after `LightView` and before `FxView`, so the night mask never darkens them.

```text
WorldView     the three passes (R2)
LightView     the night mask
HealthBars    the bars (R16)   <- new
FxView        build markers, tutorial marker
```

`HealthBars` draws only the records returned by one pure function, `HealthBars.build(game) -> Array`. Each record carries `x`, `y`, `w`, `pct`, `color` and `kind`, in render pixels. The builder multiplies simulation units by `RENDER_SCALE` once; the drawing node never scales. Nothing in the record list depends on `WorldView`, so the geometry is testable without a viewport.

#### Frame guards

**R17 — Phase guards are preserved.** In `title` no dog entry and no Rowan entry is created. The guards are `world_view.gd:46` (Rowan) and `:54` (dog), and the appends they cover are `:47` and `:55`. Art bible D7 records this guard as correct. An unconditional append regresses it.

**R18 — Every `push()` has a `pop()`, and every `draw_set_transform` is reset.** One `push()` per drawing function, one `pop()` before each return, including each early return. `reset_transform()` at the top of `_draw()` clears `_xform` but leaves `alpha` alone, so a missing `pop()` leaks its alpha into every later draw of the frame **and every frame after it**, and the transform stack grows without bound. `draw_set_transform` is separate `CanvasItem` state that `reset_transform()` does not touch: the KO dog sets it at `:195` and must clear it at `:197` before any return.

#### Bounds and limits

**R19 — The sorted buffer holds at most 115 items.** `N` is the sum of ten populations: pickups 0–8, nodes 0–20, props 0–20, critters 0–6, tent 0–1, towers 0–7, fire 0–1, Rowan 0–1, enemies 0–50, dog 0–1. A typical mid-wave peak is about 75. The `title` phase is two lower, at 113, because R17 removes the dog and Rowan. Allocate 128 slots.

The `N_prop` upper bound of 20 is sourced from `design/gdd/game-concept.md` § v1.6 Forward Plan, milestone M2 ("16–20 native-2× props", floor of 8). It is **provisional** until system 20 defines the prop table.

**R20 — The sort is not the frame cost. This is an estimate, not a measurement.** `C(N) ≈ c · N · log₂N`, where `c` is a comparison constant and not a measured value. `c = 1.39` is the generic quicksort constant for a randomly ordered input; Godot's `sort_custom` is not verified against the vendored 4.7 source, and the input is nearly sorted each frame, so the true value is probably lower. `c = 2.0` is the conservative upper bound.

| `N` | `N · log₂N` | Comparisons at `c = 1.39` | At `c = 2.0` |
|---|---|---|---|
| 75 (typical peak) | 467 | 649 | 934 |
| 115 (R19 maximum) | 787 | 1 094 | 1 574 |

This figure is **not** expressed as a fraction of a frame. `project.yaml` has **no `performance:` block**, so no frame budget exists and the comparison count has no baseline to compare against. ADR-0001 records this estimate and deliberately sets no number; the budget transfers to a measurement-led performance ADR (`architecture.md:619`). The larger per-frame cost is the procedural draw stream, which the v1.6 prop bake reduces.

### States and Transitions

The World Renderer holds no state, so it has no transitions of its own. Its draw modes are keyed on `Game.phase`, which system 8 owns.

| Phase | Sorted pass | Notes |
|---|---|---|
| `title` | Pads only. No dog, no Rowan. | The R17 guard. The title dog draws above the mask, which is the light channel, not this system. |
| `day` | Full | Rowan is active. Towers may be unbuilt. |
| `dusk` | Full | The first wave is foreshadowed. |
| `night` | Full | The peak item count. |
| `dawn` | Full | Enemies clear; effects drain. |
| `gameover` | Frozen state | The last frame of the run stays on screen. |

`fx_view.gd:54` reads a `"win"` phase that `game.gd` never sets. It is not this system's state, and this GDD records it as an open question, not a rule.

### Interactions with Other Systems

| System | Direction | Interface | Owner | Status |
|---|---|---|---|---|
| 1 World Layout | Upstream | `RENDER_SCALE`, `RENDER_W/H`, `BOUNDS`, `CAMPFIRE` | System 1 | Implemented |
| 9 Dog | Upstream | `dog.x`, `dog.y`, `dog.ko`, `dog.facing`, `dog.moving`, `dog.hurtFlash` | System 9 | Implemented |
| 11 Enemies | Upstream | `game.enemies`, `Enemy.uid`, `e.dead`, `e.type`, `e.web_windup`, `e.web_x`, `e.web_y` | System 11 | Implemented |
| 13 Towers | Upstream | `pad.tower`, `tower.type`, `tower.level`, `tower.broken`, `tower.hp/maxHp` | System 13 | Implemented |
| 14 World & Nodes | Upstream | `world.nodes`, `world.pads`, `world.tent`, `world.campfire`, `world.critters`, `world.bg` | System 14 | Implemented |
| 18 Sir Rowan | Upstream | `rowan.x`, `rowan.y`, `rowan.facing`, `rowan.anim_state()` | System 18 | Implemented |
| 20 Sprite Library & Art Builder | Upstream | `dog_frame`, `dog_frame_white`, `spider`, `spider_white`, `tower_frames`, `rowan_frames`; **anchor registry**; **prop registry** | System 20 | Frames implemented. Registry shape fixed by ADR-0002; values **provisional** — no GDD |
| 22 Night Lighting | Downstream | Draws its mask above this node, below `HealthBars` | System 22 | Implemented |
| 23 HUD | Downstream | `fx_view` draws above `HealthBars` | System 23 | Implemented |
| 30 Ground & Decals | Upstream | The baked background and the decal art | System 30 | **Provisional** — no GDD, no art |
| 31 Combat Feedback | Downstream | Draws above this node | System 31 | **Not built** |
| 32 Atmosphere | Downstream | Draws above this node | System 32 | **Not built** |

**Two interfaces this GDD assumes but cannot fully cite.** Systems 1 and 20 have no GDD, so two contracts stay provisional:

1. **The anchor registry (system 20).** `anchor_of(sprite_id: String) -> Vector2i`, in render pixels, validated at load by `validate_all()`. ADR-0002 fixes the shape; system 20 owns the values.
2. **The prop registry (system 20).** A record carries an `occludes` flag and a `role`. A record with `occludes: true` becomes a sorted `prop` entry. A record with `occludes: false` is painted into the background instead. Both the background bake and the sort list read the same registry, so a prop cannot be drawn twice or not at all (OQ-5).

If either system's eventual GDD disagrees with these two shapes, the disagreement is recorded here and resolved before system 28 lands.

**Two redraw dependencies.** `main.gd:69` calls `world_view.queue_redraw()` every frame; the node never redraws itself. The same function must call `HealthBars.queue_redraw()`. `main.gd:62–67` also sets `world_view.position` from the shake value in render pixels: the node is not scaled, so the shake moves every world pixel but changes no sort key.

## Formulas

Three formulas carry behaviour. The item-count bound and the sort cost are stated as constants R19–R20 in Detailed Design.

### F1 — Depth order

The depth-order formula is defined as:

`depth_before(a, b) = (a.y < b.y) or (a.y == b.y and (a.rank < b.rank or (a.rank == b.rank and (a.x < b.x or (a.x == b.x and a.id < b.id)))))`

**Variables:**

| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `a`, `b` | sorted item | four keys each | calculated | Two entries in the sort buffer |
| `a.y`, `b.y` | float | 0.0–270.0, sim units | calculated | Ground coordinate. Never NaN |
| `a.x`, `b.x` | float | 0.0–480.0, sim units | calculated | Ground coordinate. Never NaN |
| `a.rank`, `b.rank` | int | 0–9 | constant (R8 table) | Stored kind index, not looked up |
| `a.id`, `b.id` | int | local to its kind; `−4`–`65535` | calculated (R9) | Per-kind identity, assigned at creation |
| result | bool | `{true, false}` | calculated | True when `a` draws before `b` |

**Output Range:** boolean. For `(rank, id)` pairs that differ, exactly one of `depth_before(a, b)` and `depth_before(b, a)` returns true. The predicate must be irreflexive, asymmetric, transitive and total. A single `<=` in any key destroys asymmetry and the order becomes a preorder.

The total-order property holds **only if every `(rank, id)` pair is unique across the buffer**. `id` is read only when `y`, `rank` and `x` all tie, and `rank` identifies the kind, so identities need to be distinct only among entries of one rank. A duplicate pair makes the comparator a strict partial order, and `sort_custom` may then return any permutation of that pair. Node 0 and pad 0 both exist on a legal frame and do not collide, because rank 1 and rank 5 are compared first.

**Example:** a tower at `y = 200.0, rank = 5, x = 300.0, id = 2`; an enemy at `y = 200.0, rank = 8, x = 300.0, id = 41`. `y` and `x` tie, `rank` 5 < 8, so the tower draws first. Move the tower to `y = 200.1` and the enemy draws first, whatever the rank. That is R8's "`y` dominates".

### F2 — Anchor blit position

The blit-position formula is defined as:

`blit_left = flip ? cx + a.x − w : cx − a.x`  and  `blit_top = cy − a.y`, where `cx = S · x` and `cy = S · y`

**Variables:**

| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `x`, `y` | float | 0.0–480.0, 0.0–270.0, sim units | calculated | Entity ground coordinate, unrounded |
| `S` | int | 2 | constant (`WorldLayout.RENDER_SCALE`) | Simulation-to-render factor |
| `cx`, `cy` | float | 0–960, 0–540, render px | calculated | Ground coordinate in render pixels |
| `a.x`, `a.y` | int | 0–`w`, 0–`h`, render px | data file (`Vector2i`, system 20 registry, R11) | Pixel count from the texture edges to the anchor |
| `w`, `h` | int | 16–128, 16–192, render px | constant (texture size) | Texture width and height. Measured: dog 40×48, spider 24×20, rabbit 18×32, Rowan 48×56, tower 128×192 |
| `flip` | bool | `{true, false}` | calculated | Mirror about the anchor |
| `blit_left`, `blit_top` | float | −`w`–960, −`h`–540, render px | calculated | Top-left handed to the draw call |

**Output Range:** `blit_left` ∈ [−`w`, 960] and `blit_top` ∈ [−`h`, 540]. Neither is clamped. A texture may hang up to its own width or height outside the render space, so culling stays the caller's job.

Round **once**, at `blit_left` and `blit_top`. Never round `x`, `y`, `cx` or `cy` before this point (R14a).

**Symmetric anchor:** with `a.x = w/2`, the flipped branch gives `cx + w/2 − w = cx − w/2`, which is the unflipped branch. The two paths are identical for every `x` and every **even** `w`. An odd `w` has no integer half, so a symmetric anchor requires an even texture width. `validate_all()` rejects it at load (R11).

**Example:** a dog texture of `w = 40, h = 48` render pixels, anchor `(20, 48)`, at `x = 240.0, y = 200.0`. Then `cx = 480` and `cy = 400`. Unflipped: `left = 480 − 20 = 460`, `top = 400 − 48 = 352`. Flipped: `left = 480 + 20 − 40 = 460`. Identical.

### F3 — The dog record invariant

The canopy cut removed F3's runtime consumer. The formula stays because it states the anchor rule that ADR-0002 and ADR-0001 both rely on: the dog's occupied rect equals its blit rect.

`left = S · dog.x − W_d/2`, `top = S · dog.y − H_d`, `w = W_d`, `h = H_d`

**Variables:**

| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `dog.x` | float | 0.0–480.0, sim units | calculated | Dog ground x, unrounded |
| `dog.y` | float | 0.0–270.0, sim units | calculated | Dog ground y, unrounded |
| `S` | int | 2 | constant (`WorldLayout.RENDER_SCALE`) | Simulation-to-render factor |
| `W_d` | int | 40, render px | constant (dog texture, F2) | Dog cell width |
| `H_d` | int | 48, render px | constant (dog texture, F2) | Dog cell height |
| `left`, `top` | float | −20–940, −48–492, render px | calculated | Rect top-left, unrounded |

**Output Range:** `left` ∈ [−20, 940], `top` ∈ [−48, 492]. `w` and `h` are fixed. Do **not** clamp to the 960×540 render space: a clamp shrinks or grows the area by the off-screen amount.

**Derived invariant:** with the dog anchor at `(20, 48)`, `left = S · dog.x − a.x` and `top = S · dog.y − a.y`. The formula therefore **equals the dog's blit rect** from F2. One assertion catches an anchor regression. The invariant breaks if the registry moves the dog anchor off bottom-centre.

**Example:** the dog at `(240.0, 200.0)` gives `left = 460`, `top = 352`, so the rect is `(460, 352, 40, 48)`, which equals F2's blit position. At the map edge, `(5.0, 20.0)` gives `(−10, −8, 40, 48)`.

## Edge Cases

Every entry names the condition, the exact outcome, and one of four resolutions: **assert** (a debug-build error), **skip** (draw nothing), **fallback** (draw something else) or **clamp**. `assert()` is stripped in a release build, so every **assert** row also names its release action.

### Ordering

- **If two items share the same `(rank, id)`**: assert at list build [assert]. The release build drops the later entry and calls `push_error`. The pair is the final tie-break key, so a duplicate removes the total order.
- **If any `y` is NaN**: assert at insertion [assert]. A release build skips the item [skip]. NaN fails every comparison, so the comparator stops being an order.
- **If any `y` is infinite**: assert [assert]. A release build skips the item [skip]. The item would sort to one end of the list.
- **If a finite `y` lies outside 0–270**: keep the true value and do not clamp [draw]. Off-screen spawns are legal, and a clamp moves the ground point. Skip the item only when its sprite bounds miss the canvas [skip].
- **If two items differ only below one render pixel**: order by the unrounded simulation `y` [draw]. Rounding happens at blit time and never changes a sort key (R14a).
- **If an item kind has no rank entry**: assert at list build [assert]. A missing rank is a registry error, not a draw error. The release build drops the entry and calls `push_error`.

### Degenerate frames

- **If the item list is empty**: the background and ground passes draw; the sorted pass draws nothing [skip]. No assert.
- **If every item shares one `y`**: rank, then `x`, then `id` decide the order [draw]. The result is deterministic.
- **If `game == null`**: return before pass 1 [skip]. This covers editor preview and teardown. `HealthBars.build(null)` returns an empty array (UI-8).

### Entities mid-lifecycle

- **If an enemy still has `dead == true` in the array**: omit its entry [skip]. The update removes it later in the frame.
- **If a pickup has `life <= 0`**: omit its entry [skip]. Keep the guard even though the update removes it first: draw order must not depend on update order.
- **If a pickup has no `uid`**: assert at creation [assert]. The pickup factory assigns the uid; a draw-time key is never invented. The release build never appends an id-less pickup.
- **If a critter has `alive == false`**: omit its entry [skip].
- **If `pad.tower == null`**: omit the entry and draw nothing for that pad [skip]. An empty pad stays invisible.
- **If a tower has `broken == true`**: draw frame 0 at 0.32 alpha with the rubble marks, and produce no bar record [fallback]. The broken branch returns before the bar.
- **If a tower type has no frames**: draw the lantern procedural [fallback]. Art is data-driven and optional.
- **If a tower type has frames but no anchor record**: `validate_all()` calls `push_error` and skips the sprite [skip], and the lantern draws [fallback]. The `Vector2(32, 64)` default at `world_view.gd:127` is removed by R15.
- **If a tower has `maxHp <= 0`**: produce no bar record, and assert in a debug build [skip]. This prevents a division by zero.
- **If an enemy has `hp > maxHp`**: clamp the fill fraction to 1.0 [clamp]. The current enemy site uses `maxf(0.0, hp / maxHp)` at `world_view.gd:384`, which bounds only from below. The two tower sites are guarded by `hp < maxHp` at `:114` and `:158`, so their fraction cannot exceed 1. The enemy site is guarded by `hp < maxHp or type == "armored" or type == "boss"` at `:382`, so an armored or boss enemy draws its bar at any health, and its fill would run past the border.

### Sir Rowan

- **If `rowan_frames(state)` returns an empty array**: draw the procedural fallback [fallback]. The sprite is optional.
- **If the state is `"asleep"` and no frames exist**: draw the curled procedural body [fallback].

### The dog

- **If `ko > 0`**: draw the idle frame at anchor `(20, 48)`, turned 90° about that anchor through `draw_set_transform`, alpha 0.8, plus the three gold stars. Draw no dash, flash, web or weapon overlay [fallback]. KO has priority over every other dog state, and R18 requires the transform reset before the return at `:201`.

### The boss

- **If the boss is the Widow**: her body and her 2× status fx draw in one sorted entry at her `y` [draw]. No fringe test applies, because there are no canopy passes.

### The prop

- **If a prop texture is null**: skip the entry [skip].
- **If a prop has no anchor record**: `validate_all()` calls `push_error` and skips the sprite [skip].
- **If a prop record carries `occludes: false`**: it is painted into the background and never becomes an entry [skip]. It cannot be drawn twice.
- **If a prop's `y` lies outside 0–270**: keep the true value [draw]. The rule for every entry applies.

### The anchor registry

- **If an anchor returns a non-integer**: it cannot, because the accessor returns `Vector2i` (R11) [assert]. The compiler rejects a `float` return instead.
- **If an anchor lies outside `[0, w] × [0, h]`**: assert at load [assert]. `validate_all()` calls `push_error` and skips the sprite.
- **If the `size` field disagrees with the loaded texture**: assert at load [assert]. `validate_all()` calls `push_error` and skips the sprite.
- **If the texture width is odd and the anchor is symmetric**: assert at load [assert]. A symmetric anchor needs an even width, because exact mirroring on an odd width needs a half-integer anchor, which R11 forbids. A flipping odd-width sprite would shift 1 px on every turn. `validate_all()` calls `push_error` and skips the sprite. All symmetric art today is even-width: dog 40, spider 24, Widow 48, Rowan 48.

### Health bars

- **If a tower is broken**: produce no record [skip].
- **If a tower has `maxHp <= 0`**: produce no record [skip].
- **If an enemy has `hp >= maxHp`, is not armored and is not the boss**: produce no record [skip].
- **If `hp < 0`**: clamp `pct` to 0 [clamp]. The record still draws its border.
- **If `pct` is below `1 / (2·w)`**: the fill rounds to 0 render px, and the bar shows its border alone [draw].

### Buffer and cost

- **If drawable items exceed 128**: grow the scratch buffer to the next power of two and draw every item [fallback]. Never truncate: a truncation drops live enemies. Log one warning in a debug build.
- **If the scratch list is reused between frames**: clear it at the start of `_draw` [draw]. A retained entry draws twice.

## Tuning Knobs

| Knob | Value | Location | Safe range | Gameplay aspect |
|---|---|---|---|---|
| Rank order (R8) | 0–9 as listed | constant table | reorder only with a review | What a tie on `y` puts in front |
| Sorted buffer | 128 | constant | ≥ 115, power of two | Dropped entries at the wave peak |
| `RENDER_SCALE` | 2 | `WorldLayout` | fixed by the render surface | Every anchor and bar width |
| Tower bar fill | 32×4 render px | UI-2 | 24–48 wide | Readability of tower condition at night |
| Enemy bar fill | 32×4, boss 80×4 | UI-2 | 24–48, boss 64–96 | Readability of threat condition |
| 40% mark | `roundf(0.4 · w)` | UI-5 | 0.3–0.5 | When the tower warning appears |

The anchor values are a knob too, but system 20 owns them (R11).

## Dependencies

### Upstream — what this system reads

| System | Supplies | Hard or soft | State |
|---|---|---|---|
| 1 World Layout | `RENDER_SCALE`, `RENDER_W/H`, `BOUNDS` | **Hard** — no render without the scale | Implemented, no GDD |
| 14 World & Nodes | `nodes`, `pads`, `tent`, `campfire`, `critters`, `bg` | **Hard** | Implemented |
| 20 Sprite Library & Art Builder | `dog_frame`, `spider`, `tower_frames`, `rowan_frames`; anchor registry; prop registry | **Hard** for frames; **provisional** for the two registries | Frames implemented, no GDD |
| 9 Dog | `x`, `y`, `facing`, `ko`, `dash`, `hurtFlash`, `invuln`, `slowTimer` | **Hard** | Implemented |
| 11 Enemies | `game.enemies`, `Enemy.uid`, `e.dead`, `e.type`, `e.web_windup`, `e.web_x`, `e.web_y` | **Hard** | Implemented |
| 13 Towers | `pad.tower`, `type`, `level`, `broken`, `hp/maxHp` | **Soft** — zero towers is a valid frame | Implemented |
| 18 Sir Rowan | `x`, `y`, `facing`, `anim_state()` | **Soft** — a procedural fallback exists | Implemented |
| 30 Ground & Decals | The 960×540 background, decal art | **Hard** at v1.6; satisfied by a procedural bake today | No GDD, no art |

### Downstream — what draws above this system

| System | Renders | Consequence for this one |
|---|---|---|
| 22 Night Lighting | The darkness mask | Every world pixel this system draws is darkened by it. `HealthBars` sits above it (R16). |
| 31 Combat Feedback | Hit, block and kill effects | **Not built.** These draw above the mask by design. |
| 23 HUD | Text and menus | Draws above everything. It does not own the world-anchored bars: `HealthBars` does (R16). |
| 32 Atmosphere | Vignette, embers, mist | **Not built.** Draws above the mask. |

### Bidirectional consistency

**The reverse direction cannot be checked.** Both upstream systems this document needs most, 1 and 20, have **no GDD**, so nothing here can be confirmed from the other side. Three specific risks:

1. **The anchor registry's unit.** This GDD fixes render pixels and `Vector2i` (R11). ADR-0002 agrees. System 20's GDD must agree too.
2. **The prop registry's `occludes` flag.** No prop table exists. ADR-0002 adds the flag to the sprite record, but the prop table itself has no owner. Without it, the ground/prop split has no data to read and system 28 cannot ship.
3. **The background bake scale.** `build_world_surface` authors at 480×270 and calls `s.scale(RENDER_SCALE, RENDER_SCALE)` (`art_builder.gd:905–912`). The v1.6 background is therefore a 2× upscale today, which art bible §3 forbids. System 30 must bake at 960×540. **This system draws whatever texture it is handed and cannot detect the difference** — a 2× background and a native-2× background are the same 960×540 texture.

### The dependency this system creates

Four systems draw above it, and none may call `queue_redraw()` on it. The pass order lives inside one `_draw()`, so a downstream system that needs to interleave must add a pass, not a node. `HealthBars` is the one node added above this pass, and system 22 must keep the mask below it.

## Visual/Audio Requirements

A renderer applies the art bible to one pass. This section does not extend the art bible. `project.yaml` has no `performance:` block and no frame budget exists, so no requirement here asserts a frame time.

### What the system must make visible

The system makes depth visible. The dog stands in front of the spider behind him and behind the prop in front of him.

- **VR1** — One texture pixel is one render pixel. No texture in any pass draws at another scale.
- **VR2** — Every anchor is a whole number of render pixels (R11).
- **VR3** — The blit rounds once, at `blit_left` and `blit_top` (F2). It never rounds `x`, `y`, `cx` or `cy`.
- **VR4** — The 960×540 background draws at the origin with no transform.
- **VR5** — No draw enables a smoothing or interpolating filter. The art bible names no filter mode.
- **VR6** — A symmetric anchor needs an even width, because a flipped sprite mirrors about its anchor (R12).

### Palette duties

| Owned here | Source | Enforced by |
|---|---|---|
| Native 2× before any upscale | Art bible §3 read test | VR1, VR5, VR6 |
| Shape first: never hide a silhouette, keep the sort honest | Principle 1 | R8, R9, F1 |

| Owned elsewhere | Owner | Why not here |
|---|---|---|
| Warm hero ranking (`ember` is the dog) | 20 for albedo, 22 for the mask | This pass cannot tint or brighten |
| Phase grade | Authored world art, 32 | The mask changes coverage, never colour |
| Warm source allocation | 20, 22 | This pass draws no light |
| The red carve-out | 20 | This pass adds no hue and removes none |
| UI palette | 23, 24, and R16's bar rules | §4's UI rules are chrome rules |
| Dither at pool edges | **Unassigned** in the art bible | §4 names the effect and no owner |
| Vignette, embers, mist | 32 | Draws above this node |
| Combat feedback colour and pulse | 31 | Draws above this node |

### What the system must not do

- **N1** — No runtime upscale. No 480×270 texture enters this pass, and the v1.6 background must bake at 960×540. This system cannot tell a 2× background from a native one.
- **N2** — No filtered sampling.
- **N3** — No colour operation: no tint, multiply, lookup table, additive blend or brightness curve.
- **N4** — No radial warm source and no glow. Warmth is painted, never lit.
- **N5** — No dither.
- **N6** — No un-anchored draw. The `Vector2(32, 64)` fallback at `world_view.gd:127` is removed (R15).
- **N7** — No half-pixel anchor, offset or position.
- **N8** — No rotation except the KO dog's 90° turn (R10's exemption).
- **N9 — No alpha outside the state table below.** An alpha encodes one state. A new state adds a row here before it adds a call site.

| Alpha | State | Site |
|---|---|---|
| 1.0 | No state — fully opaque | Every other draw |
| 0.32 | Broken tower | `:128` |
| 0.8 | Dog KO, enemy stunned | `:196`, `:349` |
| 0.75 | Enemy hit flash | `:352` |
| 0.7 | Dog hurt flash, critter white flash | `:214`, `:177` |
| 0.45 | Dog invulnerable blink | `:235` |
| 0.33, 0.22, 0.11 | Dog dash echoes, three trailing images | `:206–207` |
| 0.3 | Ground shadow | `:142`, `:189`, `:244`, `:344` |
| 0.22 | Critter hop shadow | `:171` |
| 0.85 | Web strands on the dog | `:220` |
| 0.25–0.55 | Enemy web telegraph, shrinking as the web falls | `:327` |
| 0.22–0.38 | Widow enraged pulse | `:336` |

- **N10** — No resize of the composed surface.

### Readability constraints

- **RC1** — Zero prop pixels on a health bar. This is structural: `HealthBars` draws after `LightView` and after `WorldView` (R16).
- **RC2** — A prop draws in one place. It is either baked into the background or one sorted entry, never both (R9's `occludes` rule).

### Audio

This system produces no sound. System 26 Audio owns every cue this layer implies, and a draw-order event carries none.

## Game Feel

A renderer has one feel target: depth that holds still. The player must read which thing is in front. A frame that reads differently twice has no depth.

- **GF1 — Depth is a function of `y`.** While an actor's `y` stays on one side of another's, the order does not change. An actor that crosses another's `y` changes the order once.
- **GF2 — Oscillation is accepted.** An actor whose `y` wobbles across another's flips every frame. The flip is still deterministic, because rank, then `x`, then `id` decide every tie. Accepted for v1.6.
- **GF3 — Occlusion, not clipping.** The player sees a leaf or a trunk in front of a body, not a body cut by a line.
- **GF4 — Contact at the anchor.** Every entry's ground point sits on its anchor, so the sprite meets the ground plane where its shadow touches it.
- **GF5 — No animation lives here.** Other systems choose the frames. This pass adds no motion, no easing and no shake.

## UI Requirements

- **UI-1** — Health bars do not draw in this node. They draw in `HealthBars`, after `LightView` and before `FxView` (R16).
- **UI-2** — A bar is world-anchored and its geometry is stated in **render pixels**. A tower bar is a 32×4 fill inside a 2-pixel `ink` border on every side (36×8 total), its top edge at `2·tower.y − 92`. An enemy bar is a 32×4 fill with the same border, its top edge at `2·e.y − 34`. A boss bar is an 80×4 fill, its top edge at `2·e.y − 68`. `HealthBars.build` multiplies the simulation coordinate by `RENDER_SCALE` once; the drawing node applies no scale.
- **UI-3** — A bar draws only when its owner is damaged. An armored or boss enemy always shows one (`world_view.gd:382`). A broken tower shows none, and a tower with `maxHp <= 0` shows none.
- **UI-4** — The fill width is `roundf(w · pct)` render pixels, clamped to `[0, w]`, so a bar at very low health draws a 0-pixel fill and shows only its border.
- **UI-5** — **A camp-built tower's bar carries no hue.** The fill is `cream` and the border is `ink`. The 40% mark is one `cream3` column, 2 render pixels wide and the border's full height, at `left + roundf(0.4 · w)`. **No tower bar uses `green4`, `green` or `red`.** Art bible `:439` refuses a safe green, `:442` makes cream-on-ink the information pairing, `:443` gives camp state no hue, and `:478` refuses a meter on a camp prop. A boss bar is `red`; any other enemy bar is `eye` — both are Danger under `:438`, so both are legal. Art bible `:488` records `red` against `green` as the failing pair under deuteranopia and protanopia, so the tower bar uses neither.
- **UI-5a — Design test.** A night frame shows no green and no red on a camp-built tower.
- **UI-6** — This pass draws no text, icon or menu. Systems 23 HUD and 24 UI Theme own those.
- **UI-7** — A bar is never covered, by a prop or by the night mask (RC1, R16).
- **UI-8** — The records come from one pure function, `HealthBars.build(game) -> Array`. Each record is `{x, y, w, pct, color, kind}` in render pixels. The function reads `Game` and a render scale, holds no node reference, and returns an empty array when `game == null`.

## Cross-References

| Referenced system | What this GDD takes from it | GDD |
|---|---|---|
| 1 World Layout | `RENDER_SCALE`, `RENDER_W/H`, bounds | absent |
| 9 Dog | `x`, `y`, `facing`, `ko` | absent |
| 11 Enemies | `game.enemies`, `Enemy.uid`, `e.dead`, `e.type`, web telegraph fields | absent |
| 13 Towers | `pad.tower`, `type`, `level`, `broken`, `hp/maxHp` | absent |
| 14 World & Nodes | nodes, pads, tent, campfire, critters, `bg` | absent |
| 18 Sir Rowan | `x`, `y`, `facing`, `anim_state()` | absent |
| 20 Sprite Library & Art Builder | frame accessors, anchor registry, prop registry | absent |
| 22 Night Lighting | the mask drawn above this pass, below `HealthBars` | absent |
| 23 HUD | text and menus drawn above this pass | absent |
| 30 Ground & Decals | the 960×540 background | absent |
| 31 Combat Feedback | effects drawn above the mask | absent |
| 32 Atmosphere & Grading | vignette, embers, mist | absent |

Twelve references, zero existing GDDs. `/review-all-gdds` Phase 2c has nothing to check from the other side. Two ADRs now fix parts of the contract: ADR-0001 (depth sort key and identity) and ADR-0002 (anchor registry), both `Proposed`.

## Acceptance Criteria

Each criterion names its evidence type from `.claude/docs/coding-standards.md`. All 15 are BLOCKING.

**Test doubles and fixtures.** Two doubles make the draw path observable: `RecordingPainter` implements the `CanvasPainter` call surface and records each call in order, and `RecordingBlitter` records each `_blit_at`. Both write to one shared, ordered log and both track transform-stack depth. `WorldView` exposes its painter and blitter as injectable fields for this purpose.

The staging harness is `tests/staging/world_renderer_stage.gd`. It builds four named fixtures:

- `fixture_depth` — dog at `(240, 200)`, spider at `y = 190`, prop at `y = 210`.
- `fixture_tied_y` — six entries at `y = 200`, differing in rank, `x` and id.
- `fixture_full_buffer` — 115 entries, one kind population each at its R19 bound.
- `fixture_title` — `phase == "title"`.

A retained screenshot is named `world-renderer-<check>-<run-date>.png`. The harness writes the run date; no criterion hardcodes a design date.

- **AC-1** — **BLOCKING** (Logic) — `depth_before` is a named static function, not an anonymous lambda. It compares `y`, then `rank`, then `x`, then `id`, each with strict `<`. It is irreflexive, asymmetric, transitive and total for distinct `(rank, id)` pairs.
  - *Verify*: `tests/unit/world_renderer_order_test.gd` runs `depth_before` over every ordered pair of `fixture_tied_y` and every permutation of it.
- **AC-2** — **BLOCKING** (Logic) — `y` outranks `rank`, and texture height is not a sort key. A tall prop above a short pickup draws first, and the exact expected sequence is asserted.
  - *Verify*: `tests/unit/world_renderer_order_test.gd` with `fixture_depth` and a hand-written expected order.
- **AC-3** — **BLOCKING** (Integration) — The recorded call log shows the R2 order, with no source inspection: `draw_texture(bg, Vector2.ZERO)` first under no transform, then each pad footprint, then one `_blit_at` per sorted entry in comparator order. The painter's transform at its first procedural call has scale `RENDER_SCALE`. A pass with no items logs no call.
  - *Verify*: `tests/integration/world_renderer_pass_test.gd` injects `RecordingPainter` and `RecordingBlitter` into `WorldView` and asserts the log for `fixture_depth`, an empty-world fixture and `fixture_full_buffer`.
- **AC-4** — **BLOCKING** (Logic) — Each entry stores its `rank` as an integer equal to the R8 value for its kind, and the comparator reads no dictionary. Removing the `kind` key from every item after list build leaves the sort result unchanged.
  - *Verify*: `tests/unit/world_renderer_order_test.gd` compares each stored rank against an expected map of all ten kinds, then sorts with `kind` deleted and compares the order.
- **AC-5** — **BLOCKING** (Logic) — Every id follows R9: `node`, `tower`, `critter` and `prop` use their registry index, `pickup` uses `Game.alloc_pickup_uid()`, `enemy` uses `Enemy.uid`, and the four singletons use `-1` to `-4`. Every `(rank, id)` pair in `fixture_full_buffer` is unique.
  - *Verify*: `tests/unit/world_renderer_id_test.gd` builds one entry per kind plus 50 enemies and asserts each id's source and the uniqueness of the pair set.
- **AC-6** — **BLOCKING** (Logic) — Every anchor is a `Vector2i`, so a non-integer anchor cannot exist. Each anchor lies in `[0, w] × [0, h]`, its `size` matches the loaded texture, and a symmetric anchor sits at `floor(w/2)` on an odd-width texture. `validate_all()` returns a failure list and registers no record for a bad sprite; it does not rely on `assert()`.
  - *Verify*: `tests/unit/world_renderer_anchor_test.gd` iterates every record against its texture size and parity, and feeds `validate_all()` one out-of-range anim, one wrong `size` and one odd-width symmetric anchor.
- **AC-7a** — **BLOCKING** (Logic) — `WorldView` defines no `_blit` and no `_blit_scaled`. Every texture draw calls `_blit_at`, except the KO dog at `world_view.gd:195–196` (R10's single exemption). The tower anchor is read through `anchor_of()`, so no `Vector2(32, 64)` default exists.
  - *Verify*: `tests/unit/world_renderer_anchor_test.gd` greps the parsed script for both deleted symbols and drives the eleven inventory sites through `RecordingBlitter`.
- **AC-7b** — **BLOCKING** (Logic) — The F2 and F3 fixtures hold: a dog at `(240.0, 200.0)` with anchor `(20, 48)` on a 40×48 texture blits at `(460, 352)`, the flipped result is identical, and the F3 rect equals that blit.
  - *Verify*: `tests/unit/world_renderer_anchor_test.gd` asserts both branches and the F3 equality against the exact rect.
- **AC-8** — **BLOCKING** (Integration) — Enemy, Widow and tower bars draw in `HealthBars`, which sits after `LightView` and before `FxView` in the node tree, and a bar keeps full value under the night mask.
  - *Verify*: `tests/integration/world_renderer_pass_test.gd` asserts the sibling order and the call log, plus the retained screenshot `world-renderer-bars-above-mask-<run-date>.png` from `fixture_depth` at night, with lead sign-off.
- **AC-9** — **BLOCKING** (Logic) — Bar geometry is in render pixels: tower fill 32×4 with a 2-px border, top edge `2·tower.y − 92`; enemy fill 32×4, top `2·e.y − 34`; boss fill 80×4, top `2·e.y − 68`. An enemy with `hp` above `maxHp` fills to exactly 1.0 and never past the border.
  - *Verify*: `tests/unit/world_renderer_bar_test.gd` asserts each record's `x`, `y` and `w` for a tower at `(120, 200)`, a spider and the Widow, then asserts `pct == 1.0` for `hp = maxHp + 10` on an armored enemy.
- **AC-10** — **BLOCKING** (Logic) — A broken tower produces no record, and a tower with `maxHp <= 0` produces no record. A healthy boss or armored enemy always produces one.
  - *Verify*: `tests/unit/world_renderer_bar_test.gd` over four fixtures: broken, `maxHp == 0`, healthy armored, healthy boss.
- **AC-11** — **BLOCKING** (Logic) — At the R19 maximum of 115 items, the sorted pass draws every item and truncates none. At 116, the buffer grows to the next power of two. `WorldView` clears the scratch list at the start of each `_draw`. This criterion sets no frame-time or memory threshold: `project.yaml` has no `performance:` block, no frame budget exists, and no ADR fixes one (R20).
  - *Verify*: `tests/unit/world_renderer_buffer_test.gd` with `fixture_full_buffer`, then 116 entries, then a second `_draw` that must not repeat the first frame's entries.
- **AC-12** — **BLOCKING** (Logic) — The R17 phase guard holds: `fixture_title` creates no dog entry and no Rowan entry, and `fixture_depth` at `day` creates both.
  - *Verify*: `tests/unit/world_renderer_order_test.gd` asserts the entry kinds in the recorded log for both phases.
- **AC-13** — **BLOCKING** (UI) — A tower bar records `cream` on `ink` and no `green4`, `green` or `red`; an enemy bar records `eye`; the boss records `red`. The 40% mark is one `cream3` column, 2 render pixels wide, at `left + roundf(0.4 · w)`.
  - *Verify*: `tests/unit/world_renderer_bar_test.gd` asserts every record's colours against the art bible names, plus the retained screenshot `world-renderer-tower-bar-<run-date>.png` at night, with lead sign-off.
- **AC-14** — **BLOCKING** (Visual/Feel) — The dog draws in front of a spider behind him and behind a prop in front of him. Two retained captures from the same run, at least one second apart, keep that order.
  - *Verify*: screenshots `world-renderer-depth-order-<run-date>-a.png` and `-b.png` from `fixture_depth` in `tests/staging/world_renderer_stage.gd`, plus lead sign-off.
- **AC-15** — **BLOCKING** (Logic) — Every `push()` has a matching `pop()`, and every `draw_set_transform` is reset. The recorded transform-stack depth is 0 at the end of `_draw`, never goes negative, and `alpha` is 1.0 at the end of the frame.
  - *Verify*: `tests/integration/world_renderer_pass_test.gd` reads the depth and alpha from `RecordingPainter` after `fixture_depth`, including a KO dog frame.

> **Test registration.** `tests/unit/` is flat and every file is registered in `tests/test_runner.gd`. Each new `world_renderer_*_test.gd` therefore adds its own registration and its own suite line in the run summary. No test references `WorldView` today, so every Logic criterion above fails before its story lands.

## Open Questions

- **OQ-1 — No frame budget.** `project.yaml` has no `performance:` block, so the sort cost in R20 has no target to meet. ADR-0001 records the estimate and deliberately sets no number. The budget transfers to a measurement-led performance ADR (`architecture.md:619`).
- **OQ-2 — ADRs.** ADR-0001 (depth sort key) and ADR-0002 (native-2× registry and anchors) are written and `Proposed`. Four critical ADRs remain unwritten: the two-backend drawing contract, seeded RNG streams, the save slice registry and the single mask writer. A `Proposed` ADR still blocks the stories it governs.
- **OQ-3 — Anchor units (resolved).** ADR-0002 decides the unit: render pixels, as an integer pixel count from the texture's left and top edges. System 20 still owns the registry and still has no GDD.
- **OQ-4 — The 2× background.** `build_world_surface` authors at 480×270 and then scales by `RENDER_SCALE` (`art_builder.gd:905–912`). Art bible §3 forbids the upscale. System 30 must bake at 960×540, and this system cannot detect the difference.
- **OQ-5 — Prop data (partly resolved).** ADR-0002 adds the `occludes` flag and the sprite `role`. The prop table itself still has no owner; system 20 or 27 defines it.
- **OQ-6 — Dither has no owner.** Art bible §4 states the rule and names no system. No pass draws it today.
- **OQ-7 — Nothing above this pass exists.** Systems 31 and 32 are not built, so the effects that would draw above the mask are absent. System 22's mask is real.
- **OQ-8 — The `"win"` phase is dead.** `fx_view.gd:54` and `:345` read it, but `game.gd` sets only `title`, `day`, `dusk`, `night`, `dawn` and `gameover`. Owner: system 23 HUD.
- **OQ-9 — The installed engine version is unrecorded.** `docs/engine-reference/godot/VERSION.md` reads `NOT DETERMINED`. `/setup-engine` §3 records it.
- **OQ-10 — The gather ring sits under the mask.** It draws at `world_view.gd:70`, inside the node's sorted entry, while the build and tutorial markers draw in `fx_view.gd` above the mask. Owner: system 23 HUD. R4 records the difference and does not change it.
- **OQ-11 — The systems index disagrees.** `design/gdd/systems-index.md:100` lists system 30 Ground & Decals as depending on 21 World Renderer, while this GDD lists 30 as upstream. One of the two is wrong.
- **OQ-12 — ADR-0002 mandates the canopy split this revision cuts.** The user decided on 2026-11-11 to remove the split and make plants `prop` entries at rank 2. ADR-0002 states the opposite: "The canopy **must** split into two records per tree, `CROWN` and `FRINGE`", and its record schema carries `role: FRINGE` with a 6-pixel rise bound. The cut removes that reason for the field. ADR-0002 needs amendment before it moves to `Accepted`, or this decision needs reversal. This GDD follows the user's decision and does not edit the ADR.
- **OQ-13 — ADR-0002's blit signature cannot express the KO dog.** The ADR declares the rotated KO path out of scope and keeps the registry rotation-free. R10 keeps that path as its single exemption, so AC-7a states the exemption instead of claiming every draw uses `_blit_at`. A later ADR must give the path an anchor rule or replace it.
