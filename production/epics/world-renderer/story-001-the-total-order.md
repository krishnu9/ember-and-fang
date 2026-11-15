# Story 001: The total order

> **Epic**: World Renderer
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: L
> **Manifest Version**: N/A — `docs/architecture/control-manifest.md` absent
> **Last Updated**: 2026-11-12

## Context

A `y`-only sort draws two objects at the same `y` in an arbitrary order, and it
gives a tall prop and a short pickup the same chance to cover each other. This story
replaces the sort with a four-key total order: `y`, then `rank`, then `x`, then `id`.
The comparator is a named static function, so a test drives it directly. The story
also proves the order on screen, because the sort exists to be seen.

**GDD**: `design/gdd/world-renderer.md`
**Requirement**: `TR-world-renderer-005`, `-006`, `-007`, `-008`, `-021`, `-022`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Depth sort key
**ADR Decision Summary**: Entries sort on `y`, `rank`, `x`, `id`, every step a strict
`<`. `rank` is stored as an int at build time from the R8 table, so the comparator
reads no kind string and no dictionary.
**ADR Version**: 2026-11-11

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: `Array.sort_custom` takes a `Callable`. A named static method is
passed as `Callable(WorldView, "depth_before")`. Verify that the static form binds
without an instance.

**Control Manifest Rules (this layer)**: N/A — no control manifest exists.

---

## Acceptance Criteria

*From GDD `design/gdd/world-renderer.md`, scoped to this story:*

- [ ] **AC-1** — `depth_before` is a named static function, not an anonymous
      lambda. It compares `y`, then `rank`, then `x`, then `id`.
  *Verify*: `tests/unit/world_renderer_order_test.gd` runs `depth_before` over
  every ordered pair of `fixture_tied_y` and every permutation of it.
- [ ] **AC-2** — `y` outranks `rank`, and texture height is not a sort key. A tall
  prop above a short pickup draws first.
  *Verify*: `tests/unit/world_renderer_order_test.gd` with `fixture_depth` and a
  hand-written expected order.
- [ ] **AC-4** — Each entry stores its `rank` as an integer equal to the R8 value
  for its kind, and the comparator reads no dictionary. The sort reads no `String`
  kind: a `DepthEntry` has no such field, so a lookup cannot exist.
  *Verify*: `tests/unit/world_renderer_order_test.gd` compares each stored rank
  against an expected map of all ten kinds, then asserts `depth_before` reads only
  `y`, `rank`, `x` and `id`.
- [ ] **AC-14** — The dog draws in front of a spider behind him and behind a prop in
  front of him. Two retained captures from the same run, at least one second apart,
  keep that order.
  *Verify*: screenshots `world-renderer-depth-order-<run-date>-a.png` and `-b.png`
  from `fixture_depth` in `tests/staging/world_renderer_stage.gd`, plus lead
  sign-off.

---

## Implementation Notes

*Derived from ADR-0001 Implementation Guidelines:*

- `DepthEntry` has four fields: `y: float`, `rank: int`, `x: float`, `id: int`.
  There is no `kind` field.
- `y` and `x` are **unrounded** simulation units. Rounding happens at blit time and
  never changes a sort key.
- The short-circuit form is the implementation:

  ```gdscript
  static func depth_before(a: DepthEntry, b: DepthEntry) -> bool:
      if a.y != b.y:
          return a.y < b.y
      if a.rank != b.rank:
          return a.rank < b.rank
      if a.x != b.x:
          return a.x < b.x
      return a.id < b.id
  ```

- `<=` anywhere in that function is a defect. It breaks irreflexivity, and
  `sort_custom` may then misorder.
- The rank table is fixed: `pickup 0, node 1, prop 2, critter 3, tent 4, tower 5,
  fire 6, rowan 7, enemy 8, dog 9`.
- `y` and `x` are never NaN and never infinite. The comparator's equivalence with
  GDD F1's expanded form rests on that.
- Sort cost is an estimate (`N log2 N`), not a measurement. No frame budget exists.

---

## Out of Scope

- Story 002: the id sources and the buffer bound.
- Story 003: the three passes and the transform stack.
- Story 004: anchors and the single blit.
- Story 005: health bars.

---

## Files

- `scripts/ui/world_view.gd` — modified (`DepthEntry`, `depth_before`, the R8 rank
  constants and `RANK_BY_KIND`, the sorted pass built from `DepthEntry`)
- `tests/staging/world_renderer_stage.gd` — created, the four named fixtures and the
  two-capture path
- `tests/staging/world_renderer_stage.tscn` — created
- `tests/unit/world_renderer_order_test.gd` — created, 6 test functions
- `tests/test_runner.gd` — modified (suite registration)

---

## QA Test Cases

*Written by qa-lead at story creation.*

- **AC-1**: `depth_before` is a total order.
  - Given: `DepthEntry` values from `fixture_tied_y` — six entries at `y = 200`,
    distinct in `rank`, `x` and `id`.
  - When: the test calls `WorldView.depth_before(a, b)` for every ordered pair and
    over every permutation of the fixture.
  - Then: for every distinct pair exactly one of `depth_before(a, b)` and
    `depth_before(b, a)` is true. `depth_before(a, a)` is false. The relation is
    transitive over the permutations.
  - Edge cases: equal `y` with equal `rank` and equal `x` (the `id` decides), a
    single-entry list, an empty list.
  - Test: `tests/unit/world_renderer_order_test.gd`.

- **AC-2**: `y` outranks `rank`, and height is not a key.
  - Given: `fixture_depth` — dog at `(240, 200)` rank 9, spider at `y = 190`
    rank 8, prop at `y = 210` rank 2. Plus a test-local pair: a tall prop above a
    short pickup.
  - When: the test sorts the entries with `depth_before`.
  - Then: the hand-written sequence holds — spider, then dog, then prop. The tall
    prop draws before the short pickup, so texture height is not a sort key.
  - Edge cases: two entries one render pixel apart in `y`.

- **AC-4**: `rank` is stored; no kind read.
  - Given: one `DepthEntry` per kind, all ten kinds.
  - When: the test reads each stored `rank` and compares it to the R8 map.
  - Then: every stored rank equals its R8 value. `DepthEntry` has no `kind` field.
    A parse scan of `depth_before` shows reads of `y`, `rank`, `x` and `id` only,
    with no dictionary indexing and no `String` kind.
  - Edge cases: all ten ranks present at once.

- **AC-14**: Depth order on screen. *Deferred — needs a build run.*
  1. Run the staging harness `tests/staging/world_renderer_stage.gd` with
     `fixture_depth`.
  2. Capture the frame. Save it as
     `production/qa/evidence/world-renderer-depth-order-<run-date>-a.png`.
  3. Wait at least one second. Capture again. Save it as
     `production/qa/evidence/world-renderer-depth-order-<run-date>-b.png`.
  4. Confirm the dog draws in front of the spider (`y = 190`) and behind the prop
     (`y = 210`).
  5. Confirm both captures keep the same order.
  6. Get lead sign-off.

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- `tests/unit/world_renderer_order_test.gd` — must exist and pass (AC-1, AC-2,
  AC-4 are Logic criteria; a screenshot alone does not close this story)
- Two retained captures in `production/qa/evidence/`
- Sign-off in `production/qa/evidence/world-renderer-depth-order-evidence.md`

**Status**: [x] Created — suite run 1837 checks, 0 failures (story-003 baseline 1025,
+812). Captures: `production/qa/evidence/story-001-the-total-order/`.
Sign-off: `production/qa/evidence/story-001-the-total-order-evidence.md`.

---

## Dependencies

- Depends on: `production/epics/sprite-library/story-001-sprite-record-and-anchor-table.md`
- Unlocks: `production/epics/world-renderer/story-002-identity-and-the-sort-buffer.md`,
  `production/epics/world-renderer/story-003-the-three-passes.md`

## Completion Notes

**Completed**: 2026-11-12
**Criteria**: 4/4 passing
- AC-1 — `world_renderer_order_test.gd::_ac1_depth_before_is_a_total_order` and `::_ac1_transitive`
- AC-2 — `::_ac2_y_outranks_rank` and `::_ac2_one_render_pixel_apart`
- AC-4 — `::_ac4_rank_is_stored` and `::_ac4_comparator_reads_no_dictionary`
- AC-14 — OBSERVED in `production/qa/evidence/story-001-the-total-order/`, with sign-off in `production/qa/evidence/story-001-the-total-order-evidence.md`

**Deviations**: None
**Test Evidence**: `tests/unit/world_renderer_order_test.gd` — suite 1837 checks, 0 failures at the time of implementation; the suite now reads 1969 with 0 failures
**Reviewed by**: `/code-review` on 2026-11-12, APPROVED WITH SUGGESTIONS
**Note**: the exhaustive permutation loop added 812 checks of the 1837. The check count is high for the criteria it proves.
