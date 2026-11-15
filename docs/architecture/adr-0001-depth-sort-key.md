# ADR-0001: Depth Sort Key for the World Renderer

## Status

Accepted

> **Who may move this to `Accepted`: the user, or `technical-director` on the
> user's explicit confirmation. No other agent, and no skill on its own.**
> Why this is stated here: stories referencing a `Proposed` ADR are set `Blocked`,
> and epics require `Accepted`, so the field needs a named owner.

## Date

2026-11-11

## Last Verified

2026-11-11

## Revision

2026-11-11 — amended for the World Renderer GDD's canopy cut (`world-renderer.md:9`,
OQ-12). The cut changes this ADR in five places:

- R2 is **three passes**, not six. The canopy crown and canopy fringe passes are
  gone, and the overlay pass left the node in R16.
- The buffer bound is **115 items**, not 114 (GDD R19). The title phase is 113.
- GDD requirements were renumbered. Old R24–R25 became **R19–R20**. Old
  R20–R22 became R16–R18. R23 is deleted.
- The title-phase guard is **R17**, not R21.
- F1 now states the `(rank, id)` uniqueness form itself. This ADR no longer
  corrects it.

Nothing in the four-key comparator, the rank table or the identity scheme changes.
The canopy left the sort and became a `prop` at rank 2, which the rank table
already holds.

2026-11-11 — corrections from `/architecture-review`. Three citations were wrong
and are fixed: the GDD row now cites AC-5 in place of AC-10, because GDD AC-10 is
the broken-tower bar-record criterion and not a sort criterion; the `Blocks` row
dropped `architecture.md:558`, which is ADR-0002's registry row; and the
validation criteria dropped an AC-10 claim that named a "50 sorts" test the GDD
does not have. No decision changed.

## Decision Makers

User (project owner). Claude Code (drafting). `/architecture-review` under
`technical-director` reviewed the draft on 2026-11-11; its verdict was FAIL for
coverage, which reflects the ADRs not yet written, not this document's
correctness. **No engine-specialist review has run, and no receipt records one.**
The Engine Compatibility section below is a reference-document audit, not a
specialist validation.

## Summary

The world renderer sorts every visible object with one `y` key in an anonymous
lambda (`world_view.gd:62`), so entries that share a `y` order arbitrarily and
the frame changes between runs. This ADR fixes a four-key order — `y`, `rank`,
`x`, `id` — compared by a named static function with a strict `<` at every step,
and fixes a stable identity scheme for each kind.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (`4.7.stable`, probed 2026-11-11) |
| **Domain** | Rendering |
| **Layer** | Presentation |
| **Knowledge Risk** | HIGH — 4.5, 4.6 and 4.7 are post-LLM-cutoff (`docs/engine-reference/godot/VERSION.md`) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `modules/rendering.md`, `breaking-changes.md`, `deprecated-apis.md` |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | Prove that a static function name converts to a `Callable` for `Array.sort_custom`. Run `.claude/scripts/godot-parse-check.gd`, because `--check-only` is not a reliable parse check. |

Two facts have no source in the pinned reference:

- `NOT SOURCEABLE — `Array.sort_custom` stability`. The GDD asserts it is not
  stable (`world-renderer.md:61`). The `id` tie-break makes stability
  irrelevant, but only if identities are unique.
- `NOT SOURCEABLE — static method reference as `Callable``. The fallback is
  `Callable(WorldView, "depth_before")`. Use it if the short form fails the parse
  check.

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 — GDD F3 states the dog anchor rule that makes the dog's occupied rect equal its blit rect, and that rule needs the dog anchor `(20, 48)` from ADR-0002's registry. The canopy cut removed F3's runtime consumer, but the formula and the anchor rule stay (`world-renderer.md:284`). Accept ADR-0002 first. |
| **Enables** | None. |
| **Blocks** | Epic — System 21 World Renderer (v1.6). Systems 28 and 30 builds (`architecture.md:622`, the OQ-6 row that names this ADR by number). `architecture.md:558` is ADR-0002's registry row and does not block on this decision. |
| **Ordering Note** | This ADR's Layer is Presentation, because the layer map puts system 21 there (`architecture.md:56`). `architecture.md:561` nevertheless lists the depth sort among the six critical ADRs. It binds through the Blocks row, not through the layer heuristic. |

## Context

### Problem Statement

One `y` key cannot order a ground decal, an actor and a prop that share a
`y`. `Array.sort_custom` is not stable and both source arrays compact, so the
order of a tie depends on the array position, and that position changes when a
neighbour dies. The same frame state can draw two different pictures.

### Current State

`scripts/ui/world_view.gd:62`:

```gdscript
list.sort_custom(func(a, b): return a["y"] < b["y"])
```

Each item is an untyped `Dictionary`. `world_view.gd:65` reads `item["kind"]`.
`deprecated-apis.md:49` records untyped `Array` and `Dictionary` as a deprecated
pattern.

The two compaction sites are `enemies.gd:345–347` and `game.gd:926`, `:965`.
Array position is therefore not an identity.

### Constraints

- GDScript only. The view is immediate-mode `_draw()` (`world_view.gd:18`), so
  the engine's scene-graph ordering is unavailable by construction.
- Simulation runs at 480×270 with `WorldLayout.RENDER_SCALE = 2`.
- No frame budget exists. `project.yaml` has no `performance:` block (GDD OQ-1).
- The comparator must be unit-testable without a viewport.
- `Array.sort_custom` is not stable.

### Requirements

- The order must be a total order on every legal frame.
- Every identity must be stable for the life of its entity, not for the life of
  the array.
- The comparator must be a named static function, so a test can call it.
- Every rank must be stored on the entry. The comparator performs no dictionary
  lookup.
- The buffer must hold at most 115 entries, with 128 slots allocated (GDD R19).

## Decision

Entries sort on four keys, compared in this order. Every step uses a strict `<`.

| # | Key | Type | Unit | Source |
|---|---|---|---|---|
| 1 | `y` | float | simulation | entity ground point, **unrounded** |
| 2 | `rank` | int | 0–9 | the R8 table, stored at build time |
| 3 | `x` | float | simulation | entity ground point, **unrounded** |
| 4 | `id` | int | — | assigned at entity creation |

`y` is never rounded. GDD Edge Case `world-renderer.md:315` settles this: rounding
happens at blit time and never changes a sort key. Two items that differ by less
than one render pixel still order by their true `y`.

### Architecture Diagram

```text
WorldView._draw()
  |
  +-- pass 1  background      one texture, no sort
  +-- pass 2  ground          pad footprints only, never sorted
  +-- pass 3  sorted objects  ---> _scratch: Array[DepthEntry]
                                    _scratch.sort_custom(depth_before)
                                    for entry in _scratch: draw
```

The canopy split is cut (GDD `:9`, OQ-12), so this ADR's sorted pass is the last
thing `WorldView` draws. Health bars moved to the `HealthBars` node (GDD R16).

### Key Interfaces

Both live in `scripts/ui/world_view.gd`. A test builds `DepthEntry` values
directly and never instantiates `WorldView`.

```gdscript
## One entry in the sorted pass. All four keys are resolved before the sort runs.
class DepthEntry:
    var y: float      ## ground y, simulation units. Never NaN, never infinite
    var rank: int     ## 0-9, from the R8 table, stored at build time
    var x: float      ## ground x, simulation units. Never NaN, never infinite
    var id: int       ## stable identity, assigned at entity creation

## True when `a` draws before `b`. Total order for distinct (rank, id) pairs.
static func depth_before(a: DepthEntry, b: DepthEntry) -> bool:
    if a.y != b.y:
        return a.y < b.y
    if a.rank != b.rank:
        return a.rank < b.rank
    if a.x != b.x:
        return a.x < b.x
    return a.id < b.id
```

The short-circuit form is equivalent to GDD F1's expanded expression. Their
equivalence rests on two exclusions the Decision enforces: `y` and `x` are
finite, so `a.y != b.y` implies one of `a.y < b.y` and `b.y < a.y`.

### The rank table

Lower rank draws first at equal `y`. The values come from GDD R8 and stay there.
This ADR does not restate them, so the table has one owner.

### Identity, per kind

Every identity is assigned at **entity creation**, never when the list is built.

| Kind | Rank | Identity | Stable because |
|---|---|---|---|
| `pickup` | 0 | `Game.alloc_pickup_uid()` | A monotonic counter, owned by `Game`, starting at 1 |
| `node` | 1 | index in `world.nodes` | Nodes are never removed |
| `prop` | 2 | index in system 20's prop registry | The registry is fixed at load |
| `critter` | 3 | index in `world.critters` | Fixed spawn list |
| `tent` | 4 | `-1` | One tent |
| `tower` | 5 | pad index | Pads are never removed |
| `fire` | 6 | `-2` | One fire |
| `rowan` | 7 | `-3` | One Rowan |
| `enemy` | 8 | `Enemy.uid` (`enemy.gd:5–7`) | Starts at 1, only increases |
| `dog` | 9 | `-4` | One dog |

**The reserved negative constants are safe** because `Enemy._next_uid` starts at
1 and only increases. No entity uid reaches a negative value.

**`pickup` is the only kind that needs new code.** Pickups are untyped
Dictionaries, appended at `dog.gd:263` and `enemies.gd:454`. `Game` gains one
monotonic counter and one accessor, `alloc_pickup_uid() -> int`. A pickup-only
counter cannot collide with an enemy uid in a way the comparator can observe,
because rank 0 and rank 8 are compared before `id`.

### Uniqueness is scoped to `(rank, id)`

The required invariant is **(rank, id) unique at list build**, not `id` unique
across the buffer. GDD F1 states this form (`world-renderer.md:252`), and GDD
AC-5 verifies it (`:561`).

An `id`-only rule is unsatisfiable on a legal frame. `node`, `tower`, `critter`
and `prop` identities are each an index that starts at 0, so a frame with node 0,
pad 0 and critter 0 occurs in normal play. `rank` separates them before `id` is
read, so the order still holds.

### Implementation Guidelines

- The comparator **must** be the named static function `depth_before`. It
  **must never** be an anonymous lambda.
- Every key **must** compare with a strict `<`. The comparator **must never**
  use `<=` or `>=`.
- Each entry **must** store `rank` as an `int` at build time. The comparator
  **must never** read a `String` kind or perform a dictionary lookup.
- Each entry **must** carry an `id` assigned at entity creation. The list builder
  **must never** use array position as the identity.
- The list builder **must never** iterate `game.enemies` or `game.pickups` by
  index for identity. Both compact with `remove_at`.
- The builder **must** assert that `(rank, id)` is unique across the buffer.
- The builder **must** assert that `y` and `x` are finite, at insertion. A release
  build **must** skip the entry instead (GDD `:312–313`). It **must never**
  sanitise a non-finite value to a finite one: a sprite at `0.0` draws at the
  world's top edge, which is a visible defect and not an absent one.
- The scratch array **must** be a member reused across frames, cleared at the top
  of `_draw` (GDD AC-11 `:575`). It **must** allocate 128 slots (GDD R19 `:175`)
  and grow to the next power of two when exceeded (GDD `:374`). It **must never**
  truncate.
- The sorted pass **must never** contain a ground mark (GDD R4).
- The `title` phase **must** omit the dog and Rowan entries (GDD R17).

## Alternatives Considered

### Alternative 1: `Node2D.y_sort_enabled` / `z_index`

- **Description**: Give each entity a scene node and let the engine order it.
- **Pros**: No sort code in the project. The engine maintains the order.
- **Cons**: `y_sort_enabled` orders **child nodes**, and the world is one
  `CanvasItem`'s immediate-mode `_draw()` with no per-entity children
  (`world_view.gd:18–92`). Adopting it replaces the drawing architecture. It also
  offers no `rank` key and no `id` tie-break, and it cannot split one asset into a
  crown behind an actor and a fringe in front of him.
- **Estimated Effort**: Larger. It replaces the view, not the sort.
- **Rejection Reason**: The world has no node per entity, and the scene graph
  supplies two of the four required keys and neither of the other two.

### Alternative 2: Bucket by `y` band, then insertion-sort each bucket

- **Description**: Split the buffer into fixed-height bands, then sort within a
  band.
- **Pros**: Near-linear when the frame is almost sorted. Cheap for small moves.
- **Cons**: The band width becomes a new tuning knob. Entries near a band edge
  still need the full comparator. Ties inside a band still need `rank`, `x` and
  `id`. Two data structures replace one.
- **Estimated Effort**: The same.
- **Rejection Reason**: It keeps every tie-break of the chosen design and adds a
  knob. It is the chosen design plus cost.

## Consequences

### Positive

- One frame state draws one picture, on every run and on every machine.
- The comparator is callable from a unit test with no viewport and no `Game`.
- The rank table is one ordered list a designer can read.
- Every entity carries an identity that survives array compaction.

### Negative

- Every kind must supply a stable identity. `pickup` needs new code at two call
  sites and one counter on `Game`.
- The comparator costs one GDScript call per comparison. The static function
  removes the per-frame lambda allocation, but not the call.

### Neutral

- A new kind needs a rank row and an identity rule.
- `rank` is stored, so it is computed once per entry per frame.

## Risks

- **A duplicate `(rank, id)` enters the buffer.** `sort_custom` may then return
  any permutation of that pair. Mitigation: the builder asserts uniqueness.
- **Someone restores an anonymous lambda.** Mitigation: AC-1 names the static
  function, and a test calls it directly.
- **The `rank` table is edited without re-reading the art bible's occlusion
  intent.** Mitigation: R8 carries a reason column for every row.
- **`sort_custom` stability stays unproven.** Mitigation: the `id` key makes it
  irrelevant. The uniqueness assert is what makes that true.
- **The comparator's cost grows with `N`.** Mitigation: R19 bounds `N` at 115, and
  R20 estimates the cost. The estimate is not a measurement.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `world-renderer.md` | R5–R9: four keys, rank stored, stable ids | The Decision fixes the key order and the identity table |
| `world-renderer.md` | F1 `depth_before` | Defined as a named static function, with the `(rank, id)` uniqueness scope |
| `world-renderer.md` | R19: 115 items, 128 slots | The scratch-buffer guideline |
| `world-renderer.md` | AC-1, AC-2, AC-5, AC-11 | Testable through the static function, the id sources and the buffer bound |
| `world-renderer.md` | R4: ground marks leave the sorted pass | A must-never guideline |
| `architecture.md` | TR-21-001: "depth-sorted every frame, every actor blits once" | The total order and the once-per-entity uniqueness rule |

## Performance Implications

- **CPU**: The sort only. R20 estimates about 823 comparisons at `N = 91`, near
  1% of a 60 Hz frame. No measurement exists.
- **Memory**: 128 `DepthEntry` instances, allocated once and reused. A few KiB.
  Not measured.
- **Load Time**: None.
- **Network**: Not applicable.

## Migration Plan

1. Add `DepthEntry` and the static `depth_before` to `world_view.gd`.
2. Add a member scratch array, 128 slots, cleared at the top of `_draw`.
3. Build one entry per drawn object, with `rank` from the R8 table.
4. Add `Game.alloc_pickup_uid()`, and write the uid at `dog.gd:263` and
   `enemies.gd:454`.
5. Add the `(rank, id)` uniqueness assert and the finite `y`/`x` check.
6. Delete the lambda at `:62`.
7. Prove the `Callable` conversion with `.claude/scripts/godot-parse-check.gd`.

**Rollback plan**: restore the `y`-only lambda at `:62`, and remove the scratch
array. The buffer is per-frame and owns no persistent state, so no save file
changes.

## Correction list

This ADR supersedes the three-key form. The rename is `kind` → `rank`. Every row
below is written by this pass, except the last, which records history and stays.

| File | Line | Correction |
|---|---|---|
| `docs/architecture/architecture.md` | 561 | `(y, kind, x)` → `(y, rank, x, id)`, and the canopy is no longer in the sort |
| `docs/architecture/architecture.md` | 622 | OQ-6 says "three-key sort… the `kind` order" |
| `design/gdd/systems-index.md` | 418 | `(y, kind, x)` → `(y, rank, x, id)` |
| `design/gdd/game-concept.md` | 333 | milestone M1b names the three-key sort |
| `design/gdd/reviews/world-renderer-review-log.md` | 47 | records the old `:12` conflict — left as history |

The GDD rows this list used to carry are already fixed by the GDD's own revision
(`:13`, `:252`).

## Validation Criteria

- AC-1: `depth_before` is a named static function and a total order.
- AC-2: `y` outranks `rank`. A tall sprite above a short one draws behind it.
- AC-5: every id follows R9, and `(rank, id)` is unique across `fixture_full_buffer`.
- AC-11: 115 entries all draw, and none is truncated. At 116 the buffer grows to
  the next power of two (GDD AC-11 `:575`).
- A release build skips a non-finite `y`. It never draws the entry at `0.0`.

## Related

- ADR-0002: native-2× registry and anchors. This ADR depends on it.
- `design/gdd/world-renderer.md` — R5–R9, F1, F3, AC-1, AC-2, AC-5, AC-11
- `scripts/ui/world_view.gd:62` — the sort this ADR replaces
- `docs/architecture/architecture.md:561`, `:622` — rows this ADR supersedes
