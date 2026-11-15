# Story 002: Identity and the sort buffer

> **Epic**: World Renderer
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A — `docs/architecture/control-manifest.md` absent
> **Last Updated**: 2026-11-12

## Context

The fourth sort key needs a value that is stable and cheap. This story gives every
sortable object an `id` from one named source per kind, and sizes the scratch buffer
so a wave peak never truncates. It also guards the title phase, where the dog and
Rowan do not exist yet.

**GDD**: `design/gdd/world-renderer.md`
**Requirement**: `TR-world-renderer-009`, `-018`, `-020`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Depth sort key
**ADR Decision Summary**: Every entity carries one id assigned at creation, and
uniqueness is `(rank, id)` rather than `id`. The scratch buffer allocates 128 slots,
holds at most 115 entries, and never truncates.
**ADR Version**: 2026-11-11

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: `Array.resize()` and `Array.clear()` are cheap on a typed array.
`Array[DepthEntry]` needs `class DepthEntry` to be a `RefCounted` subtype; verify the
typed array accepts it.

**Control Manifest Rules (this layer)**: N/A — no control manifest exists.

---

## Acceptance Criteria

*From GDD `design/gdd/world-renderer.md`, scoped to this story:*

- [ ] **AC-5** — Every id follows R9: `node`, `tower`, `critter` and `prop` use their
      registry index, `pickup` uses `Game.alloc_pickup_uid()`, `enemy` uses
      `Enemy.uid`, and the four singletons use `-1` to `-4`. Every `(rank, id)`
      pair in `fixture_full_buffer` is unique.
  *Verify*: `tests/unit/world_renderer_id_test.gd` builds one entry per kind plus
  50 enemies and asserts each id's source and the uniqueness of the pair set.
- [ ] **AC-11** — At the R19 maximum of 115 items, the sorted pass draws every item
      and truncates none. At 116, the buffer grows to the next power of two.
      `WorldView` clears the scratch list at the start of each `_draw`. This
      criterion sets no frame-time or memory threshold.
  *Verify*: `tests/unit/world_renderer_buffer_test.gd` with `fixture_full_buffer`,
  then 116 entries, then a second `_draw` that must not repeat the first frame's
  entries.
- [ ] **AC-12** — The R17 phase guard holds: `fixture_title` creates no dog entry and
      no Rowan entry, and `fixture_depth` at `day` creates both.
  *Verify*: `tests/unit/world_renderer_order_test.gd` asserts the entry kinds in the
  recorded log for both phases.

---

## Implementation Notes

*Derived from ADR-0001 Implementation Guidelines:*

- The id source per kind:

  | Kind | id source |
  |---|---|
  | node, tower, critter, prop | the registry index |
  | pickup | `Game.alloc_pickup_uid()` |
  | enemy | `Enemy.uid` |
  | tent, fire, rowan, dog | `-1`, `-2`, `-3`, `-4` |

- Uniqueness is on the **pair** `(rank, id)`. Two ids may repeat across ranks.
- The scratch array is a member, allocated once at 128 slots, and cleared at the top
  of `_draw`. Never allocate it per frame.
- R19 bounds `N` at 115. A typical mid-wave peak is about 75. The title phase is
  113.
- Above 128, grow to the next power of two and draw every item. Never truncate: a
  truncation drops live enemies. Log one warning in a debug build.
- **AC-11 has a known contradiction.** Its second sentence says the buffer grows at
  116, but R19 allocates 128 and GDD `:374` grows only above 128. The QA gate
  flagged this on 2026-11-11 and the user accepted it. R19 and the fallback rule
  (`:374`) are the specification; AC-11's "at 116" clause is stale. Test the 128
  bound and the growth above 128.
- The cleared-list check needs a second `_draw`. Entries from the first frame must
  not appear twice.

---

## Out of Scope

- Story 001: the comparator and the rank table.
- Story 003: the passes and the transform stack.
- Story 004: anchors and the blit.
- Story 005: health bars.

---

## Files

- `scripts/ui/world_view.gd` — modified (R9 id sources in the static
  `build_entries`, `BUFFER_CAPACITY`, the 128-slot `_scratch` member, the growth
  above 128, `buffer_overflows` and `buffer_capacity`)
- `scripts/core/game.gd` — modified (`_next_pickup_uid`, `alloc_pickup_uid()`, its
  reset at the six run-reset sites) — required by R9, wider than first planned
- `scripts/core/dog.gd` — modified (the meat pickup carries `uid`)
- `scripts/core/enemies.gd` — modified (the drop pickups carry `uid`)
- `tests/unit/world_renderer_id_test.gd` — created, 5 test functions
- `tests/unit/world_renderer_buffer_test.gd` — created, 4 test functions
- `tests/unit/world_renderer_order_test.gd` — modified (AC-12 phase guard)
- `tests/test_runner.gd` — modified (both suites registered)

---

## QA Test Cases

*Test cases not yet defined — run /qa-plan to generate them.*

The QL-STORY-READY gate returned **GAPS** for AC-11 on 2026-11-11: the 116-item
growth clause contradicts R19's 128-slot allocation and GDD `:374`. The user
accepted the gap and chose to go on. Implement against the Acceptance Criteria
above, with the Implementation Notes' resolution of AC-11.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `tests/unit/world_renderer_id_test.gd` — must exist and pass
- `tests/unit/world_renderer_buffer_test.gd` — must exist and pass

**Status**: [x] Created — suite run 1878 checks, 0 failures (story 001 baseline 1837, +41)

---

## Dependencies

- Depends on: `production/epics/world-renderer/story-001-the-total-order.md`
- Unlocks: None

## Completion Notes

**Completed**: 2026-11-12
**Criteria**: 3/3 passing
- AC-5 — `world_renderer_id_test.gd::_ac5_one_entry_per_kind`, `::_ac5_singleton_ids`, `::_ac5_fixture_pairs_are_unique`, `::_ac5_id_sources_are_wired`, `::_ac5_pickup_uid_is_wired`
- AC-11 — `world_renderer_buffer_test.gd::_ac11_fits_without_truncation`, `::_ac11_grows_above_capacity`, `::_ac11_a_second_build_starts_clean`
- AC-12 — `world_renderer_buffer_test.gd::_ac12_phase_guard`

**Deviations**: ADVISORY — the changeset widened past the story's `## Files` to `scripts/core/game.gd`, `scripts/core/dog.gd` and `scripts/core/enemies.gd`. R9 needs the pickup uid assigned where the pickup is created, and those three files are that place.
**Test Evidence**: `tests/unit/world_renderer_id_test.gd`, `tests/unit/world_renderer_buffer_test.gd` — suite 1878 checks, 0 failures at the time of implementation; the suite now reads 1969 with 0 failures
**Reviewed by**: `/code-review` on 2026-11-12, APPROVED WITH SUGGESTIONS
