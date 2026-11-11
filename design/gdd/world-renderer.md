# World Renderer

> **Status**: In Design
> **Author**: Claude Code + user
> **Last Updated**: 2026-11-11
> **Last Verified**: 2026-11-11
> **Implements Pillar**: Pillar 1 — Readable night pressure (primary); Pillar 3 — Two hands, two builds; Pillar 4 — A loss costs the cycle, not the build
> **Creative Director Review (CD-GDD-ALIGN)**: CONCERNS (accepted) 2026-11-11

## Summary

World Renderer paints the world layer every frame: the baked 960×540 background, the ground, and one entry per visible world object, back to front. It is the only path from world state to world pixels. The v1.6 rework replaces the `y`-only sort with a three-key sort `(y, kind, x)`, separates ground from props, and retires the `_blit_scaled` upscale path.

> **Quick reference** — Layer: `Presentation` · Priority: `MVP` · Key deps: `World Layout (1)`, `Sprite Library & Art Builder (20)`

## Overview

The World Renderer is the game's only draw path for the world. Each frame it reads game state and paints, in back-to-front order: the baked background, the ground under each built tower, then one entry per visible world object. Each entry carries `y`, `kind` and `x`. The list sorts into a total order, and each entry draws itself once.

The system owns no state. It reads `Game` and writes pixels. That makes it cheap to test and dangerous to change: a wrong order is visible at once, and a duplicated draw costs frame time with no symptom.

The current build sorts on `y` alone (`world_view.gd:62`). That order is enough while every object is an upright sprite standing on the ground. It stops being enough in v1.6. The world gains ground decals, multi-part vegetation and a canopy that hangs over an actor at the actor's own `y`. Two items at the same `y` then order arbitrarily, and the frame flickers between runs. The rework adds a second and third key.

The system is also where the two art conventions meet. Procedural art is painted in 480×270 simulation coordinates through a painter multiplied by `RENDER_SCALE`. Vendored art is a native 2× texture drawn 1:1. Both must land on one 960×540 pixel grid. The rework keeps both paths and makes the seam explicit, because a prop on the wrong path is a 2× upscale, and art bible §3 forbids it.

The player feels one thing: depth. The dog stands in front of the spider behind him and behind the tree in front of him, at every frame, without the player thinking about it. Pillar 1 depends on that — a night the player cannot read is a failed night, however good it looks.

## Detailed Design

### Core Rules

#### Passes

**R1 — One draw path.** `WorldView._draw()` is the only place world geometry reaches the screen. The system reads `Game` and writes pixels. It never mutates game state.

**R2 — Six fixed passes.** Each frame runs these passes, in this order:

| # | Pass | Content |
|---|---|---|
| 1 | Background | `game.world.bg`, one 960×540 texture, drawn unscaled at origin |
| 2 | Ground | Every mark with no vertical extent |
| 3 | Canopy crowns | Foliage that must never draw in front of an actor |
| 4 | Sorted objects | Every entity with a silhouette, in sort order |
| 5 | Canopy fringe | Foliage that may cross an actor's feet |
| 6 | Overlay | Health bars |

The pass order is a constant. A pass with no items draws nothing and costs no sort.

**R3 — The background is one texture.** `game.world.bg` draws at `Vector2.ZERO` with no transform. It is the only draw call that does not pass through `CanvasPainter`.

**R4 — The ground pass carries no silhouette.** Baked decals — clearing earth, paths, stones, grass, camp detail, treeline floor — already sit inside the background texture. The ground pass carries exactly two runtime marks: the enemy web telegraph and the pad footprint. **A ground mark never enters the sorted pass.** A mark has no vertical extent, so a `y` key would place it above an actor standing in front of it.

Marks that must stay legible **above the light mask** are not ground marks. The gather ring, the build markers and the tutorial marker live in `fx_view.gd` for that reason. This system does not draw them and does not move them.

#### The sort

**R5 — Every sorted entry carries four keys.** `y`, `rank`, `x`, `id`.

**R6 — The comparator is a total order.** The keys compare in that order, each with strict `<`. `y` and `x` are simulation units, ascending. `rank` is the integer from R8. `id` is the stable entity identity from R9. The comparator is a **named static function**, not an anonymous lambda, so a unit test calls it directly. A `<=` comparison is a defect: it breaks the ordering contract.

`Array.sort_custom` is not stable, and both source arrays compact, so a tie on the first three keys resolves arbitrarily between frames without the fourth.

**R7 — `rank` is stored, not looked up.** Each item stores its rank as an integer when the list is built. The comparator compares integers and never performs a dictionary lookup.

**R8 — The rank table.** Lower rank draws first at equal `y`.

| Rank | Kind | Why this position |
|---|---|---|
| 0 | `pickup` | Ground contact. Must never cover an actor or a bar. |
| 1 | `node` | The gather target must stay findable. |
| 2 | `prop` | A baked occluder from system 20's prop table. |
| 3 | `critter` | Small life reads over a prop edge. |
| 4 | `tent` | The largest backdrop mass. |
| 5 | `tower` | Built geometry. |
| 6 | `fire` | The warm hero. Built geometry must never hide it. |
| 7 | `rowan` | Actor. |
| 8 | `enemy` | A threat must not hide behind an NPC. |
| 9 | `dog` | The player avatar is never hidden among actors. |

`kind` is a tie-break only. `y` dominates: a tree whose base is below the dog draws in front of him whatever its rank. That is why the canopy leaves the sort entirely (R14) instead of taking the last rank.

**Rank 9 serves Pillar 3.** The dog's silhouette stays in front of every other actor at an equal `y`, so the player reads his own build. R18's dog cell keeps a fringe off that silhouette.

**R9 — Every entity appears exactly once, with a stable id.** A duplicate entry doubles alpha art: a 0.32 tent shadow reads as 0.54. Ids are assigned at **entity creation**, never at list build.

| Kind | Id source | Stable because |
|---|---|---|
| `enemy` | `Enemy.uid` (`enemy.gd:7`, `_next_uid`) | Exists today |
| `pickup` | A `uid` added at append — `dog.gd:263`, `enemies.gd:454` | **To add.** Not stable today |
| `node` | Index in `world.nodes` | Nodes are never removed |
| `tower` | Pad index | Pads are never removed |
| `critter` | Index in `world.critters` | Fixed spawn list |
| `tent`, `fire`, `rowan`, `dog` | Fixed singleton id | One each |

`game.enemies` removes dead entries with `remove_at` (`enemies.gd:345–347`), and `game.pickups` does the same (`game.gd:926`, `:965`). Array position therefore changes when a neighbour dies, which is why it cannot serve as the id.

#### Positioning

**R10 — Textures go through one helper.** `_blit_at(tex, x, y, anchor, flip, alpha)`. `x` and `y` are simulation units. `anchor` is in **render pixels** and names the point of the texture that sits on the entity's ground coordinate.

**R11 — Anchors are one table, one unit, integers.** The table lives in system 20. Every anchor is a whole number of render pixels, measured as a **pixel count from the texture's left and top edges** to the anchor point — a length, not a pixel index. A non-integer anchor fails loud at load. Today two units coexist: `TOWER_ANCHORS` is used as simulation units (`world_view.gd:108`), and `ROWAN_ANCHOR` is divided by `RENDER_SCALE` at the call site (`world_view.gd:256`). That inconsistency ends with this table.

**Neither call site is buggy today.** Measured on 2026-11-11: `tower_arrow/lv1_0.png` is 128×192 with opaque bounds x 42–86 (centre 64.0) and y 80–168. Anchor `(32, 78)` read as simulation units lands that art centred on the tower's x. Read as render pixels it would sit 32 render px right of the tower. `rowan/idle_0.png` is 48×56 with opaque bounds x 13–34 (centre 23.5), and `ROWAN_ANCHOR` read as render pixels lands centred with a 1 px foot margin.

**Consequence for the migration:** moving an entry into the new table means **multiplying its value by `RENDER_SCALE`**, never relabelling it. `(32, 78)` in simulation units becomes `(64, 156)` in render pixels. A straight relabel moves every tower half its width sideways.

**R12 — Flipping mirrors about the anchor.** The flipped left edge is `cx + anchor.x - tex.get_width()`. A symmetric anchor gives the same result as the unflipped case.

**R13 — Procedural art keeps `CanvasPainter`.** The painter is reset and scaled by `RENDER_SCALE` at the top of `_draw()`. Vendored art draws 1:1 at native 2×. Both land on the 960×540 grid. The seam is explicit, and a prop on the wrong path is a 2× upscale.

**R14 — `_blit` and `_blit_scaled` are both deleted.** `_blit_scaled` always receives `scale = 1.0` (`world_view.gd:350`, `:352`), so it adds nothing. Their offsets become anchors in render pixels: the dog's `(-10, -24)` simulation offset becomes anchor `(20, 48)` on its 40×48 texture, and a 24×20 spider becomes `(12, 20)`.

**R15 — A missing anchor fails loud.** `world_view.gd:127` falls back to `Vector2(32, 64)` for an unknown tower type. A silent fallback hides a data defect; it becomes an assert.

#### The canopy

**R16 — The canopy splits into two surfaces with two anchors.** One surface per entity cannot put a crown behind an actor and a fringe in front of him, because `y` outranks `kind`.

- **Crown** (`canopy_back`) draws in pass 3, before every sorted object. It can never cover an actor at any `y`, and needs no guard to achieve that.
- **Fringe** (`canopy_front`) draws in pass 5, after every actor.

**R17 — The fringe obeys two rules.**

- **F1 — Height limit.** A fringe surface extends at most **6 render pixels above its own anchor**. This is an asset constraint, asserted at load. It is what stops the fringe reaching an actor's head.
- **F2 — Skip on intersection.** If a fringe entry's bounds intersect a protected rect, the entry is **skipped for that frame** and a debug counter increments. Skip, never clip: a clipped fringe leaves a hard edge that reads as a bug.

**Accepted cost.** A fringe can appear and disappear while the dog walks near it, because the skip is decided per frame. Accepted for v1.6. A fallback that draws the fringe at its 6-pixel rise would cost one branch per fringe, and the blink is short and rare enough that a playtest decides it. This is a recorded trade-off, not an unnoticed defect.

**R18 — The protected rects.** Built each frame, in render pixels:

| Rect | Extent | Source |
|---|---|---|
| Dog cell | 40×48, top-left `(dog.x·2 − 20, dog.y·2 − 48)` | Pillar 1, anchor 4 |
| The Widow | 48×40 about her anchor | Art bible §3 |
| Campfire flame core | About 20×24 above the fire anchor | The frame anchor |
| Tent damage edge | The flap or ridge break | Anchor 5 — the last warning before a rewind |

**R19 — The dog gets no draw-order privilege.** His `y` key stands. The protection is the no-cover rule, not a permanent top layer. A top-layer dog would stand in front of the tent, the tower and the fire, and the camp would read as a flat stage.

**The dog cell serves Pillar 3 and the tent edge serves Pillar 4.** A fringe that covers the dog hides the Fang Mark build the player earned. A fringe that covers the tent's damage edge hides the one warning before a rewind, and that loss would arrive unread.

#### Overlay

**R20 — Health bars draw in the overlay pass.** Enemy, Widow and tower bars leave the item draw and draw after all six passes have produced their geometry. A canopy, a decal or a prop can never cover a bar.

**R21 — Phase guards are preserved.** In `title` no dog entry and no Rowan entry is created. The guards are `world_view.gd:45` (Rowan) and `:53` (dog), and the appends they cover are `:46` and `:54`. Art bible D7 records this guard as correct. An unconditional append regresses it.

**R22 — Every `push()` has a `pop()`.** One `push()` per drawing function, one `pop()` before each return. An unbalanced pair shifts every later draw for the rest of the frame.

#### Bounds and limits

**R23 — The fringe rise is 6 render pixels, which is 3 simulation pixels.** A fringe anchor with `anchor.y` above 6 breaks the limit at load. The permitted band is `anchor.y` ∈ [0, 6]. This is an asset constraint, asserted once, not a per-frame test.

**R24 — The sorted buffer holds at most 114 items.** `N` is the sum of ten populations: pickups 0–8, nodes 0–20, props 0–20, critters 0–6, tent 0–1, towers 0–7, fire 0–1, Rowan 0–1, enemies 0–50, dog 0–1. A typical mid-wave peak is about 75. The `title` phase is two lower, because R21 removes the dog and Rowan. Allocate 128 slots.

The `N_prop` upper bound of 20 is sourced from `design/gdd/game-concept.md` § v1.6 Forward Plan, milestone M2 ("16–20 native-2× props", floor of 8). It is **provisional** until system 20 defines the prop table.

**R25 — The sort is not the frame cost. This is an estimate, not a measurement.** `C(N) ≈ c · N · log₂N`, with `c ≈ 1.39` for near-sorted-per-frame input and about `2.0` as an upper bound. At `N = 91` that is about 823 comparisons, roughly 1% of a 60 Hz frame. Godot's exact sort algorithm is not verified against the vendored 4.7 source, so treat `c` as an estimate too.

`project.yaml` has **no `performance:` block**, so no frame budget exists and this figure has no baseline to compare against. Profile before release. The larger per-frame cost is the procedural draw stream, which the v1.6 prop bake reduces.

### States and Transitions

The World Renderer holds no state, so it has no transitions of its own. Its draw modes are keyed on `Game.phase`, which system 8 owns.

| Phase | Sorted pass | Notes |
|---|---|---|
| `title` | Pads only. No dog, no Rowan. | The existing guard. The title dog draws above the mask, which is the light channel, not this system. |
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
| 11 Enemies | Upstream | `game.enemies`, `Enemy.uid`, `e.dead`, `e.type` | System 11 | Implemented |
| 13 Towers | Upstream | `pad.tower`, `tower.type`, `tower.level`, `tower.broken` | System 13 | Implemented |
| 14 World & Nodes | Upstream | `world.nodes`, `world.pads`, `world.tent`, `world.campfire`, `world.critters`, `world.bg` | System 14 | Implemented |
| 18 Sir Rowan | Upstream | `rowan.x`, `rowan.y`, `rowan.facing`, `rowan.anim_state()` | System 18 | Implemented |
| 20 Sprite Library & Art Builder | Upstream | `dog_frame`, `dog_frame_white`, `spider`, `spider_white`, `tower_frames`, `rowan_frames`; **anchor table**; **prop table** | System 20 | Frames implemented. Anchor table and prop table **provisional** — no GDD |
| 22 Night Lighting | Downstream | Draws its mask above this node | System 22 | Implemented |
| 23 HUD | Downstream | `fx_view` draws above | System 23 | Implemented |
| 30 Ground & Decals | Upstream | The baked background and the decal art | System 30 | **Provisional** — no GDD, no art |
| 31 Combat Feedback | Downstream | Draws above this node | System 31 | **Not built** |
| 32 Atmosphere | Downstream | Draws above this node | System 32 | **Not built** |

**Two interfaces this GDD assumes but cannot cite.** Systems 1 and 20 have no GDD, so two contracts are provisional:

1. **The anchor table (system 20).** `anchor_for(kind, variant) -> Vector2`, in render pixels, integers. This GDD fixes the unit and the fail-loud rule. System 20 owns the values.
2. **The prop table (system 20).** A prop record carries an `occludes` flag. A prop with `occludes: true` becomes a sorted `prop` entry. A prop with `occludes: false` is painted into the background instead. Both the background bake and the sort list read the same table, so a prop cannot be drawn twice or not at all.

If either system's eventual GDD disagrees with these two shapes, the disagreement is recorded here and resolved before system 28 lands.

## Formulas

Four formulas carry behaviour. The fringe rise limit, the item-count bound and the sort cost are stated as constants R23–R25 in Detailed Design.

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
| `a.id`, `b.id` | int | unique per frame | calculated (entity creation, R9) | Stable identity |
| result | bool | `{true, false}` | calculated | True when `a` draws before `b` |

**Output Range:** boolean. For `a.id ≠ b.id`, exactly one of `depth_before(a, b)` and `depth_before(b, a)` returns true. The predicate must be irreflexive, asymmetric, transitive and total. A single `<=` in any key destroys asymmetry and the order becomes a preorder.

The total-order property holds **only if every `id` is unique across the buffer**. Duplicate ids make the comparator a strict partial order, and `sort_custom` may then return any permutation of that pair. Two singletons that both use `0` as an id is the realistic way to break it.

**Example:** a tower at `y = 200.0, rank = 5, x = 300.0, id = 12`; an enemy at `y = 200.0, rank = 8, x = 300.0, id = 41`. `y` and `x` tie, `rank` 5 < 8, so the tower draws first. Move the tower to `y = 200.1` and the enemy draws first, whatever the rank. That is R8's "`y` dominates".

### F2 — Anchor blit position

The blit-position formula is defined as:

`blit_left = flip ? cx + a.x − w : cx − a.x`  and  `blit_top = cy − a.y`, where `cx = S · x` and `cy = S · y`

**Variables:**

| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `x`, `y` | float | 0.0–480.0, 0.0–270.0, sim units | calculated | Entity ground coordinate |
| `S` | int | 2 | constant (`WorldLayout.RENDER_SCALE`) | Simulation-to-render factor |
| `cx`, `cy` | float | 0–960, 0–540, render px | calculated | Ground coordinate in render pixels |
| `a.x`, `a.y` | int | 0–`w`, 0–`h`, render px | data file (system 20 anchor table, R11) | Pixel count from the texture edges to the anchor |
| `w`, `h` | int | 16–64, render px | constant (texture size) | Texture width and height |
| `flip` | bool | `{true, false}` | calculated | Mirror about the anchor |
| `blit_left`, `blit_top` | float | −`w`–960, −`h`–540, render px | calculated | Top-left handed to the draw call |

**Output Range:** `blit_left` ∈ [−`w`, 960] and `blit_top` ∈ [−`h`, 540]. Neither is clamped. A texture may hang up to its own width or height outside the render space, so culling stays the caller's job.

Round **once**, at `blit_left` and `blit_top`. Never round `x`, `y`, `cx` or `cy`.

**Symmetric anchor:** with `a.x = w/2`, the flipped branch gives `cx + w/2 − w = cx − w/2`, which is the unflipped branch. The two paths are identical for every `x` and every **even** `w`. An odd `w` has no integer half, so a symmetric anchor requires an even texture width. Assert it at load.

**Example:** a dog texture of `w = 40, h = 48` render pixels, anchor `(20, 48)`, at `x = 240.0, y = 200.0`. Then `cx = 480` and `cy = 400`. Unflipped: `left = 480 − 20 = 460`, `top = 400 − 48 = 352`. Flipped: `left = 480 + 20 − 40 = 460`. Identical.

### F3 — Dog protected rect

The dog-protected-rect formula is defined as:

`left = S · dog.x − W_d/2`, `top = S · dog.y − H_d`, `w = W_d`, `h = H_d`

**Variables:**

| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `dog.x` | float | 0.0–480.0, sim units | calculated | Dog ground x |
| `dog.y` | float | 0.0–270.0, sim units | calculated | Dog ground y |
| `S` | int | 2 | constant (`WorldLayout.RENDER_SCALE`) | Simulation-to-render factor |
| `W_d` | int | 40, render px | constant (R18) | Dog cell width |
| `H_d` | int | 48, render px | constant (R18) | Dog cell height |
| `left`, `top` | float | −20–940, −48–492, render px | calculated | Rect top-left |

**Output Range:** `left` ∈ [−20, 940], `top` ∈ [−48, 492]. `w` and `h` are fixed. Do **not** clamp to the 960×540 render space: a clamp shrinks or grows the protected area by the off-screen amount, and a fringe could then cover a dog standing at the edge.

**Derived invariant:** with the dog anchor at `(20, 48)`, `left = S · dog.x − a.x` and `top = S · dog.y − a.y`. The protected rect therefore **equals the dog's blit rect** from F2. One assertion catches an anchor regression. The invariant breaks if the anchor table moves the dog anchor off bottom-centre.

**Example:** the dog at `(240.0, 200.0)` gives `left = 460`, `top = 352`, so the rect is `(460, 352, 40, 48)`, which equals F2's blit position. At the map edge, `(5.0, 20.0)` gives `(−10, −8, 40, 48)`.

### F4 — Fringe skip test

The fringe-skip formula is defined as:

`fringe_skip(f, P) = exists p in P where overlap(bounds(f), p)`, and

`overlap(A, B) = (A.left < B.left + B.w) and (B.left < A.left + A.w) and (A.top < B.top + B.h) and (B.top < A.top + A.h)`

**Variables:**

| Variable | Type | Range | Source | Description |
|---|---|---|---|---|
| `bounds(f)` | rect | `w`, `h` from the fringe texture | data file (system 20) | Fringe bounds in render px |
| `P` | rect set | 1–4 rects | calculated (R18) | Protected rects this frame |
| `A.left`, `B.left` | int | −48–960, render px | calculated | Rect left edges |
| `A.w`, `A.h` | int | 20–48, render px | constant / data file | Rect sizes |
| result | bool | `{true, false}` | calculated | True means skip this fringe this frame |

**Output Range:** boolean. All four terms must be true. This is the **half-open** test: a pair that shares only one edge column does not overlap, which matches pixel coverage. The closed variant would count an edge touch as an overlap and cost an extra skip per near-miss.

No unit conversion happens inside the test. Both operands are already render pixels, so there is no rounding and exact integer comparison is safe.

**Example:** a fringe at `(200, 100, 32, 24)` covers x 200–231 and y 100–123. The dog rect `(460, 352, 40, 48)` fails the second term (`460 < 232` is false), so the fringe draws. Move the fringe to `(450, 340, 32, 24)` and all four terms hold, so the entry is skipped and the debug counter increments.

## Edge Cases

Every entry names the condition, the exact outcome, and one of four resolutions: **assert** (a build error), **skip** (draw nothing), **fallback** (draw something else) or **clamp**.

### Ordering

- **If two items share the same `(rank, id)`**: assert at list build [assert]. The id is the final tie-break key, so a duplicate removes the total order.
- **If any `y` is NaN**: assert at insertion [assert]. A release build skips the item [skip]. NaN fails every comparison, so the comparator stops being an order.
- **If any `y` is infinite**: assert [assert]. A release build skips the item [skip]. The item would sort to one end of the list.
- **If a finite `y` lies outside 0–270**: keep the true value and do not clamp [draw]. Off-screen spawns are legal, and a clamp moves the ground point. Skip the item only when its sprite bounds miss the canvas [skip].
- **If two items differ only below one render pixel**: order by the unrounded simulation `y` [draw]. Rounding happens at blit time and never changes a sort key.
- **If an item kind has no rank entry**: assert at list build [assert]. A missing rank is a registry error, not a draw error.

### Degenerate frames

- **If the item list is empty**: the background, ground and crown passes draw; the object, fringe and overlay passes draw nothing [skip]. No assert.
- **If every item shares one `y`**: rank, then `x`, then `id` decide the order [draw]. The result is deterministic.
- **If `game == null`**: return before pass 1 [skip]. This covers editor preview and teardown.

### Entities mid-lifecycle

- **If an enemy still has `dead == true` in the array**: omit its entry [skip]. The update removes it later in the frame.
- **If a pickup has `life <= 0`**: omit its entry [skip]. Keep the guard even though the update removes it first: draw order must not depend on update order.
- **If a pickup has no `uid`**: assert at creation [assert]. The pickup factory assigns the uid; a draw-time key is never invented.
- **If a critter has `alive == false`**: omit its entry [skip].
- **If `pad.tower == null`**: omit the entry and draw nothing for that pad [skip]. An empty pad stays invisible.
- **If a tower has `broken == true`**: draw frame 0 at 0.32 alpha with the rubble marks, and draw no health bar [fallback]. The broken branch returns before the bar.
- **If a tower type has no frames**: draw the lantern procedural [fallback]. Art is data-driven and optional.
- **If a tower type has frames but no anchor**: assert at load [assert]. The `Vector2(32, 64)` default at `world_view.gd:127` hides a data error and is replaced by the assert.
- **If a tower has `maxHp <= 0`**: draw no bar, and assert in a debug build [skip]. This prevents a division by zero.
- **If an enemy has `hp > maxHp`**: clamp the fill fraction to 1.0 [clamp]. All three bar sites use `maxf(0.0, hp / maxHp)` — `world_view.gd:116`, `:160`, `:384` — which bounds only from below. The two tower sites are guarded by `hp < maxHp` at `:114` and `:158`, so their fraction cannot exceed 1. The enemy site is guarded by `hp < maxHp or type == "armored" or type == "boss"` at `:382`, so an armored or boss enemy draws its bar at any health, and its fill would run past the border.

### Sir Rowan

- **If `rowan_frames(state)` returns an empty array**: draw the procedural fallback [fallback]. The sprite is optional.
- **If the state is `"asleep"` and no frames exist**: draw the curled procedural body [fallback].

### The dog

- **If `ko > 0`**: draw the idle frame rotated by 90°, alpha 0.8, plus the three gold stars. Draw no dash, flash, web or weapon overlay [fallback]. KO has priority over every other dog state.
- **If `ko > 0`**: replace the protected rect with the rotated body's bounds — x in `[dog.x, dog.x + 24]` and y in `[dog.y − 8, dog.y + 12]`, simulation units [clamp]. The standing 40×48 rect does not cover the rotated body, so a fringe could cover a KO'd dog.
- **If `game.phase == "title"`**: create no dog entry, no Rowan entry and no dog protected rect [skip].

### The boss

- **If the boss is the Widow**: protect 48×40 render pixels at her ground point [draw]. Her 2× status fx may sit under a fringe; her body may not.

### The fringe

- **If a fringe anchor rises more than 6 render pixels above its own anchor**: assert at load [assert]. A release build clamps the rise to 6 [clamp].
- **If a fringe intersects two overlapping protected rects**: skip the entry once [skip]. The result equals the union.
- **If no protected rect is active**: draw every fringe [draw].
- **If a fringe lies fully outside the canvas**: skip it before the rect test [skip].
- **If a fringe texture is null**: skip the entry [skip].

### The anchor table

- **If an anchor is not an integer, or lies outside `[0, w] × [0, h]`**: assert at load [assert].
- **If the texture width is odd and the anchor is symmetric**: assert `anchor.x == floor(w / 2)` [assert]. A 41-wide sprite uses 20, leaving 20 px and 21 px of inset.

### Buffer and cost

- **If drawable items exceed 128**: grow the scratch buffer to the next power of two and draw every item [fallback]. Never truncate: a truncation drops live enemies. Log one warning in a debug build.
- **If the scratch list is reused between frames**: clear it at the start of `_draw` [draw]. A retained entry draws twice.

## Dependencies

### Upstream — what this system reads

| System | Supplies | Hard or soft | State |
|---|---|---|---|
| 1 World Layout | `RENDER_SCALE`, `RENDER_W/H`, `BOUNDS` | **Hard** — no render without the scale | Implemented, no GDD |
| 14 World & Nodes | `nodes`, `pads`, `tent`, `campfire`, `critters`, `bg` | **Hard** | Implemented |
| 20 Sprite Library & Art Builder | `dog_frame`, `spider`, `tower_frames`, `rowan_frames`; anchor table; prop table | **Hard** for frames; **provisional** for the two tables | Frames implemented, no GDD |
| 9 Dog | `x`, `y`, `facing`, `ko`, `dash`, `hurtFlash`, `invuln`, `slowTimer` | **Hard** | Implemented |
| 11 Enemies | `game.enemies`, `Enemy.uid`, `e.dead`, `e.type` | **Hard** | Implemented |
| 13 Towers | `pad.tower`, `type`, `level`, `broken` | **Soft** — zero towers is a valid frame | Implemented |
| 18 Sir Rowan | `x`, `y`, `facing`, `anim_state()` | **Soft** — a procedural fallback exists | Implemented |
| 30 Ground & Decals | The 960×540 background, decal art | **Hard** at v1.6; satisfied by a procedural bake today | No GDD, no art |

### Downstream — what draws above this system

| System | Renders | Consequence for this one |
|---|---|---|
| 22 Night Lighting | The darkness mask | Every world pixel this system draws is darkened by it. A decal outside a light hole keeps almost no contrast. |
| 31 Combat Feedback | Hit, block and kill effects | **Not built.** These draw above the mask by design. |
| 23 HUD | Bars, text, menus | Draws above everything. |
| 32 Atmosphere | Vignette, embers, mist | **Not built.** Draws above the mask. |

### Bidirectional consistency

**The reverse direction cannot be checked.** Both upstream systems this document needs most, 1 and 20, have **no GDD**, so nothing here can be confirmed from the other side. Three specific risks:

1. **The anchor table's unit.** This GDD fixes render pixels (R11) and gives the reason. If system 20's GDD picks simulation units, one of the two must change. This GDD records the choice; it does not own the table.
2. **The prop table's `occludes` flag.** No prop table exists. If system 20's GDD does not carry this flag, the ground/prop split has no data to read and system 28 cannot ship.
3. **The background bake scale.** `build_world_surface` authors at 480×270 and calls `s.scale(RENDER_SCALE, RENDER_SCALE)` (`art_builder.gd:905–912`). The v1.6 background is therefore a 2× upscale today, which art bible §3 forbids. System 30 must bake at 960×540. **This system draws whatever texture it is handed and cannot detect the difference** — a 2× background and a native-2× background are the same 960×540 texture.

### The dependency this system creates

Four systems draw above it, and none may call `queue_redraw()` on it. The pass order lives inside one `_draw()`, so a downstream system that needs to interleave must add a pass, not a node.

## Visual/Audio Requirements

A renderer applies the art bible to one pass. This section does not extend the art bible. `project.yaml` has no `performance:` block and no frame budget exists, so no requirement here asserts a frame time.

### What the system must make visible

The system makes depth visible. The dog stands in front of the spider behind him and behind the tree in front of him.

- **VR1** — Every opaque pixel of a fringe texture lies inside the crown's opaque area.
- **VR2** — The crown carries the whole tree silhouette under every pixel the fringe covers.
- **VR3** — The two surfaces share one boundary. A fringe never draws a second outline.
- **VR4** — A skipped pixel keeps a crown value within one ramp step of its fringe value. One ramp step is a proposed tolerance, because the art bible sets none.
- **VR5** — A fringe holds no pixel below its anchor.
- **VR6** — A fringe bounds its opaque area tightly. F4 reads texture bounds, so a wide transparent margin skips too often.
- **VR7** — One texture pixel is one render pixel. No texture in any pass draws at another scale.
- **VR8** — Every anchor is a whole number of render pixels (R11).
- **VR9** — The blit rounds once, at `blit_left` and `blit_top` (F2). It never rounds `x`, `y`, `cx` or `cy`.
- **VR10** — The 960×540 background draws at the origin with no transform.
- **VR11** — No draw enables a smoothing or interpolating filter. The art bible names no filter mode.
- **VR12** — A symmetric anchor needs an even width, because a flipped sprite mirrors about its anchor (R12).

### Palette duties

| Owned here | Source | Enforced by |
|---|---|---|
| Native 2× before any upscale | Art bible §3 read test | VR7, VR11, VR12 |
| Shape first: never hide a silhouette, keep the sort honest | Principle 1 | VR1–VR6, R8 |

| Owned elsewhere | Owner | Why not here |
|---|---|---|
| Warm hero ranking (`ember` is the dog) | 20 for albedo, 22 for the mask | This pass cannot tint or brighten |
| Phase grade | Authored world art, 32 | The mask changes coverage, never colour |
| Warm source allocation | 20, 22 | This pass draws no light |
| The red carve-out | 20 | This pass adds no hue and removes none |
| UI palette | 23, 24 | §4's UI rules are chrome rules |
| Dither at pool edges | **Unassigned** in the art bible | §4 names the effect and no owner |
| Vignette, embers, mist | 32 | Draws above this node |
| Combat feedback colour and pulse | 31 | Draws above this node |

### What the system must not do

- **N1** — No runtime upscale. No 480×270 texture enters this pass, and the v1.6 background must bake at 960×540. This system cannot tell a 2× background from a native one.
- **N2** — No filtered sampling.
- **N3** — No colour operation: no tint, multiply, lookup table, additive blend or brightness curve.
- **N4** — No radial warm source and no glow. Warmth is painted, never lit.
- **N5** — No dither.
- **N6** — No un-anchored draw. The `Vector2(32, 64)` fallback at `world_view.gd:127` is removed.
- **N7** — No half-pixel anchor, offset or position.
- **N8** — No rotation except the KO dog's 90° turn.
- **N9** — No alpha except the two state alphas: broken tower 0.32, KO dog 0.8.
- **N10** — No resize of the composed surface.

### Readability constraints

- **RC1** — Zero fringe pixels on the dog (40×48) or the Widow (48×40).
- **RC2** — Zero fringe pixels on the campfire flame core (~20×24) or the tent damage edge. The tent edge is Pillar 4's last warning, and a covered edge is a loss the player never saw coming.
- **RC3** — A KO'd dog keeps protection under his rotated bounds.
- **RC4** — A fringe covers at most 6 render pixels of an actor, because the rise is 6 (R23).
- **RC5** — The covered band must not hide the actor's art-bible §3 ID trait. §3 places each trait at the highest-value point of the silhouette and lists four actors: Sir Pip's ear pair, the spider's leg arch, the Widow's abdomen, Rowan's implement. For any other actor this rule does not apply.
- **RC6** — An actor whose ground `y` is above a fringe anchor has no ceiling, because the fringe draws after every actor. The art bible sets no limit here and this GDD sets no protected rect.
- **RC7** — A health bar is never covered (R20).

### Audio

This system produces no sound. System 26 Audio owns every cue this layer implies, and a draw-order event carries none.

## Game Feel

A renderer has one feel target: depth that holds still. The player must read which thing is in front. A frame that reads differently twice has no depth.

- **GF1 — One crossing, one flip.** The order changes only when `y` changes. An actor that crosses another's `y` flips once and does not flip back on the next frame.
- **GF2 — No hysteresis.** Two items tied on `y` sort by rank, then x, then id, and stay stable while all three hold. An actor that oscillates about a boundary flips every frame. Accepted for v1.6, because the total order keeps the flip deterministic.
- **GF3 — The fringe appears in one frame.** It draws at full value from its first frame. A fade would read as a light change, which belongs to system 22.
- **GF4 — Occlusion, not clipping.** The player sees a leaf in front of a body, not a body cut by a line. VR1–VR4 carry this rule, and the 6-pixel rise (R23) keeps the hidden band small.
- **GF5 — Contact at the anchor.** Every entry's ground point sits on its anchor, so the sprite meets the ground plane where its shadow touches it.
- **GF6 — No animation lives here.** Other systems choose the frames. This pass adds no motion, no easing and no shake.

## UI Requirements

- **UI-1** — Health bars draw in the overlay pass (R20), above every actor, crown and fringe.
- **UI-2** — A bar is world-anchored and measured in render pixels. A tower bar is 16 wide on a 4-pixel ink border, its top edge at `tower.y - 46`, with a 2-pixel fill. An enemy bar is 16 wide, or 40 for the boss, its top edge at `e.y - 17`, or `e.y - 34` for the boss.
- **UI-3** — A bar draws only when its owner is damaged. An armored or boss enemy always shows one (`world_view.gd:382`).
- **UI-4** — The fill width is `roundf(w * pct)` render pixels, so a bar at very low health draws a 0-pixel fill and shows only its border.
- **UI-5** — A tower bar uses `green4` at every health. It shows the 40% mark as a 1-pixel `cream3` notch on its border, so the warning is shape and not hue. **No tower bar uses `red`.** Art bible `:474` reserves UI red for danger and `:443` gives camp state no hue, and `:488` records `red` against `green` as the failing pair under deuteranopia and protanopia. A boss bar is `red`; any other enemy bar is `eye`.
- **UI-5a — Design test.** A night frame shows no red on a camp-built tower.
- **UI-6** — This pass draws no text, icon or menu. Systems 23 HUD and 24 UI Theme own those.
- **UI-7** — A bar is never covered by a fringe (RC7).

## Cross-References

| Referenced system | What this GDD takes from it | GDD |
|---|---|---|
| 1 World Layout | `RENDER_SCALE`, `RENDER_W/H`, bounds | absent |
| 9 Dog | `x`, `y`, `facing`, `ko` | absent |
| 11 Enemies | `game.enemies`, `Enemy.uid`, `e.dead`, `e.type` | absent |
| 13 Towers | `pad.tower`, `type`, `level`, `broken`, `hp/maxHp` | absent |
| 14 World & Nodes | nodes, pads, tent, campfire, critters, `bg` | absent |
| 18 Sir Rowan | `x`, `y`, `facing`, `anim_state()` | absent |
| 20 Sprite Library & Art Builder | frame accessors, anchor table, prop table | absent |
| 22 Night Lighting | the mask drawn above this pass | absent |
| 23 HUD | bars and text drawn above this pass | absent |
| 30 Ground & Decals | the 960×540 background | absent |
| 31 Combat Feedback | effects drawn above the mask | absent |
| 32 Atmosphere & Grading | vignette, embers, mist | absent |

Twelve references, zero existing GDDs. `/review-all-gdds` Phase 2c has nothing to check from the other side. The art bible §3 ID-trait table and its `(24, 52)` Rowan ground are the only authored cross-references today.

## Acceptance Criteria

Each criterion names its evidence type from `.claude/docs/coding-standards.md`. All 12 are BLOCKING.

- **AC-1** — **BLOCKING** (Logic) — `depth_before` is a named static function, not an anonymous lambda. It compares `y`, then `rank`, then `x`, then `id`. It is irreflexive, asymmetric, transitive and total for distinct ids.
  - *Verify*: `tests/unit/world_renderer_order_test.gd` against the R8 rank table.
- **AC-2** — **BLOCKING** (Logic) — A taller sprite further up the screen draws behind a shorter sprite further down. `y` outranks `rank`, and texture height is not a sort key.
  - *Verify*: `tests/unit/world_renderer_order_test.gd` with a tall prop above a short pickup.
- **AC-3** — **BLOCKING** (Integration) — Each frame draws the six passes in R2 order: background, ground, canopy crowns, sorted objects, canopy fringe, overlay. A pass with no items issues no draw call.
  - *Verify*: inspection of `WorldView._draw()` (`scripts/ui/world_view.gd:18`) for the R2 call order.
- **AC-4** — **BLOCKING** (Logic) — A canopy fringe that intersects a protected rect is skipped whole, and a debug counter increments once. A fringe that shares only one edge still draws, because F4 is half-open.
  - *Verify*: `tests/unit/world_renderer_fringe_test.gd` for overlap, edge-touch and two overlapping rects.
- **AC-5** — **BLOCKING** (Visual/Feel) — The canopy fringe covers the tree crown and no pixel inside the dog's F3 rect, in a staged frame at the dog's `y`.
  - *Verify*: retained screenshot `production/qa/evidence/world-renderer-canopy-protected-2026-11-11.png`, plus lead sign-off.
- **AC-6** — **BLOCKING** (Logic) — Every anchor passed to `_blit_at` is an integer pixel count from the texture's left and top edges, in render pixels. Each anchor lies in `[0, w] × [0, h]`, so `x = w` is legal. A non-integer or out-of-range anchor fails its load assert. The anchor table is provisional, because system 20 has no GDD.
  - *Verify*: `tests/unit/world_renderer_anchor_test.gd` iterates each anchor against its texture size.
- **AC-7** — **BLOCKING** (Logic) — `WorldView` defines no `_blit` and no `_blit_scaled`; every texture draw uses `_blit_at`. The dog draws at anchor `(20, 48)`, so at `(240, 200)` its rect is `(460, 352, 40, 48)`, which equals the F3 protected rect.
  - *Verify*: symbol inspection, plus `tests/unit/world_renderer_anchor_test.gd` for the F2/F3 equality.
- **AC-8** — **BLOCKING** (UI) — Enemy, Widow and tower health bars draw in the overlay pass, after every sorted entry and every canopy fringe entry.
  - *Verify*: retained screenshot `production/qa/evidence/world-renderer-overlay-bars-2026-11-11.png`, with a bar under a fringe.
- **AC-9** — **BLOCKING** (Logic) — An enemy with `hp` above `maxHp` fills its bar to exactly 1.0 and never past the border.
  - *Verify*: `tests/unit/world_renderer_bar_test.gd` with `hp = maxHp + 10` on an armored enemy.
- **AC-10** — **BLOCKING** (Logic) — One frame state draws one order on every run, including entries tied on `y`, `rank` and `x`. Every id in the buffer is unique.
  - *Verify*: `tests/unit/world_renderer_order_test.gd` sorts one tied list 50 times and compares the sequence.
- **AC-11** — **BLOCKING** (Logic) — At the R24 maximum of 114 items, the sorted pass draws every item and truncates none. `WorldView` clears the scratch list at the start of each `_draw`. This criterion sets no frame-time or memory threshold: `project.yaml` has no `performance:` block, no frame budget exists, and no ADR fixes one (R25).
  - *Verify*: `tests/unit/world_renderer_buffer_test.gd` with 114 entries, plus inspection of the R25 note.
- **AC-12** — **BLOCKING** (Visual/Feel) — The dog draws in front of a spider behind him and behind a prop in front of him. Two consecutive frames keep that order.
  - *Verify*: retained screenshots `production/qa/evidence/world-renderer-depth-order-2026-11-11-a.png` and `-b.png`, plus lead sign-off.

> **Test registration.** `tests/unit/` is flat and every file is registered in `tests/test_runner.gd`. Each new `world_renderer_*_test.gd` therefore adds its own registration and its own suite line in the run summary. No test references `WorldView` today, so every Logic criterion above fails before its story lands.

## Open Questions

- **OQ-1 — No frame budget.** `project.yaml` has no `performance:` block, so the sort cost in R25 has no target to meet. Resolve it in the depth-sort ADR.
- **OQ-2 — No ADRs.** All six critical ADRs are unwritten, including the depth sort key this GDD fixes. Every criterion here describes behaviour that no accepted decision governs.
- **OQ-3 — Anchor units.** This GDD fixes render pixels (R11). System 20 owns the table and has no GDD. Which unit wins is undecided.
- **OQ-4 — The 2× background.** `build_world_surface` authors at 480×270 and then scales by `RENDER_SCALE` (`art_builder.gd:905–912`). Art bible §3 forbids the upscale. System 30 must bake at 960×540, and this system cannot detect the difference.
- **OQ-5 — Prop data does not exist.** There is no prop table and no `occludes` flag. The ground and prop split (R8) has no data source until system 20 or 27 defines one.
- **OQ-6 — Dither has no owner.** Art bible §4 states the rule and names no system. No pass draws it today.
- **OQ-7 — Nothing above this pass exists.** Systems 31 and 32 are not built, so the effects that would draw above the mask are absent. System 22's mask is real.
- **OQ-8 — The `"win"` phase is dead.** `fx_view.gd:54` and `:345` read it, but `game.gd` sets only `title`, `day`, `dusk`, `night`, `dawn` and `gameover`. Owner: system 23 HUD.
- **OQ-9 — The installed engine version is unrecorded.** `docs/engine-reference/godot/VERSION.md` reads `NOT DETERMINED`. `/setup-engine` §3 records it.
