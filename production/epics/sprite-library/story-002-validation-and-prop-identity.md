# Story 002: Validation and prop identity

> **Epic**: Sprite Library & Art Builder
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: N/A — `docs/architecture/control-manifest.md` absent
> **Last Updated**: 2026-11-12

## Context

A registry that accepts a bad record fails silently at draw time. This story adds
the two rules that reject one: a symmetric anchor on an odd-width texture, and an
out-of-range anchor. It also numbers the `PROP` rows, because system 21's sort needs
a stable `id` for a prop and the registry is where that identity is born.

**GDD**: `design/gdd/sprite-library.md`
**Requirement**: `TR-sprite-library-003`, `-004`, `-005`, `-015`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Native-2× registry and anchors
**ADR Decision Summary**: `validate_all()` runs at load in debug and release, calls
`push_error`, and registers no record for a bad sprite. `prop_index` is a 0-based
position among the `PROP` rows and `-1` for an `ACTOR`.
**ADR Version**: 2026-11-11

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: `assert()` may be stripped from an export, so it is never the only
check. The release path must run.

**Control Manifest Rules (this layer)**: N/A — no control manifest exists.

---

## Acceptance Criteria

*From GDD `design/gdd/sprite-library.md`, scoped to this story:*

- [ ] **AC-3** — A symmetric anchor on an odd-width texture is rejected, and an
      `x = w` anchor is accepted.
  *Verify*: two fixtures, one per case.
- [ ] **AC-4** — Every `PROP` record has a distinct `prop_index` in `[0, n)`, and
  every `ACTOR` record has `-1`.
  *Verify*: `prop_index_test.gd` asserts the set and the count.

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- The rejection table has four rows: anchor outside `[0, w] × [0, h]`, `size`
  differs from the texture, `anchor.x == w/2` on an odd `w`, and a required sprite
  with no record.
- Debug calls `assert()`. Release calls `push_error` and skips the sprite. Both
  paths register no record. `assert()` is never the only check.
- An optional sprite with no texture is not an error. Return empty and let the
  caller draw procedural art.
- `prop_index` is assigned once at load, in table order, as the count of `PROP`
  records that precede this one (`TR-015`). The registry is fixed after load, so
  the index holds for the run.
- `_seq()` asserts that a required sequence is non-empty. `_seq_optional()`
  tolerates a missing one (`TR-005`).
- A prop id may equal a node id or a pad id. Do not force global uniqueness;
  ADR-0001 separates them on `rank` before it reads `id`.

---

## Out of Scope

- Story 001: the record shape and the anchor table.
- Story 003: the bake and the module boundary.
- Story 004: the suite and pixel-identity proof.

---

## Files

- `scripts/autoload/art_library.gd` — modified (validate_record, assign_prop_indices, validate_all delegates)
- `tests/unit/sprite_library_validation_test.gd` — created (4 test functions, 15 checks)
- `tests/test_runner.gd` — modified (suite registration)

## QA Test Cases

*Written by qa-lead at story creation.*

- **AC-3**: A symmetric anchor on an odd-width texture is rejected, and an `x = w`
  anchor is accepted.
  - Given: two registry fixtures. Fixture A has a symmetric anchor
    (`anchor.x == w/2`) on an odd-width texture. Fixture B has `anchor.x == w`.
  - When: `validate_all()` runs over each fixture.
  - Then: Fixture A registers no record and reports the odd-width symmetric anchor
    as a failure. Fixture B registers its record and reports no failure for that
    anchor.
  - Edge cases: `anchor.x == 0`, `anchor.x == w`, an even-width symmetric anchor
    (accepted).
  - Test: `tests/unit/sprite_library_validation_test.gd`.

- **AC-4**: Every `PROP` record has a distinct `prop_index` in `[0, n)`, and every
  `ACTOR` record has `-1`.
  - Given: the registry loaded with `n` PROP records and any number of ACTOR
    records.
  - When: the test collects `prop_index` from every PROP record and every ACTOR
    record.
  - Then: the PROP `prop_index` set equals `{0, 1, ..., n-1}`, the PROP count
    equals `n`, and every ACTOR `prop_index` equals `-1`.
  - Edge cases: `n == 0` (no property rows), a table that ends on an ACTOR.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `tests/unit/sprite_library_validation_test.gd` — must exist and pass

**Status**: [x] Created — suite run 1011 checks, 0 failures (story 001 baseline 996, +15)

---

## Dependencies

- Depends on: `production/epics/sprite-library/story-001-sprite-record-and-anchor-table.md`
- Unlocks: `production/epics/sprite-library/story-004-refactor-proof.md`

## Completion Notes

**Completed**: 2026-11-12
**Criteria**: 2/2 passing
- AC-3 — `sprite_library_validation_test.gd::_ac3_odd_width_symmetric_rejected` and `::_ac3_out_of_range_rejected`, plus the real table's own `validate_all()` at load
- AC-4 — `sprite_library_validation_test.gd::_ac4_prop_indices_distinct` and `::_ac4_empty_table`

**Deviations**: None
**Test Evidence**: `tests/unit/sprite_library_validation_test.gd` — suite 1011 checks, 0 failures at the time of implementation; the suite now reads 1878 with 0 failures
**Reviewed by**: self, no independent review
**Note**: AC-4's Verify line names `prop_index_test.gd`. The tests live in `sprite_library_validation_test.gd` instead, because both criteria share the `_mixed_table()` fixture.
