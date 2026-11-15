# Story 004: Refactor proof

> **Epic**: Sprite Library & Art Builder
> **Status**: In Progress
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: S
> **Manifest Version**: N/A — `docs/architecture/control-manifest.md` absent
> **Last Updated**: 2026-11-11

## Context

This epic changes no picture. It moves code and it changes the anchor unit. This
story proves that: the suite reports the same check count with zero failures, and
the world renders pixel-identically. It is the closing story of the epic, and it
runs after the other three.

**GDD**: `design/gdd/sprite-library.md`
**Requirement**: `TR-sprite-library-010`, `-011`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: N/A — no ADR governs a verification procedure.
`TR-sprite-library-010` and `-011` are process and scope rules.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: A parse check is not a run. The captures come from a launched
build, per `.claude/docs/run-and-observe.md`.

**Control Manifest Rules (this layer)**: N/A — no control manifest exists.

---

## Acceptance Criteria

*From GDD `design/gdd/sprite-library.md`, scoped to this story:*

- [ ] **AC-6** — The suite passes before and after the refactor with the same check
  count and zero failures.
  *Verify*: `./run.sh --headless res://tests/test_runner.tscn`, 952 checks.
- [ ] **AC-8** — The world renders pixel-identically before and after the refactor.
  *Verify*: retained before and after screenshots in
  `production/qa/evidence/sprite-library-<run-date>.png`, compared, with lead
  sign-off.

---

## Implementation Notes

*Derived from GDD R10 and the epic Definition of Done:*

- **952 is the baseline before this epic.** Stories 001–003 each add a suite line,
  so the after count is higher. The criterion's own verify names 952, and that
  number is the *before* count. Record the after count and state both in the
  evidence file.
- Zero failures is the hard part. A count that rises while a failure appears is not
  a pass.
- Capture the before image **before** story 001 lands. If it is already missed, say
  so in the evidence file rather than reconstructing it from a later build.
- Both captures need the same scene and the same state. Name the scene and the
  phase in the evidence file.
- `TR-011` is a scope rule: this epic ships no new art. A capture that shows new art
  is a scope violation, not a proof.

---

## Out of Scope

- Story 001 to 003: the registry, the validation and the seam.
- Any new sprite or any art change. Systems 27–30 own the art.

---

## Files

- `production/qa/evidence/sprite-library-after-2026-11-11.png` — created (the world after the epic)
- `production/qa/evidence/sprite-library-before-2026-11-11.png` — ***not created**: no pre-epic capture was retained
- `production/qa/evidence/sprite-library-evidence.md` — created (suite counts, bake comparison, sign-off)

## QA Test Cases

*Written by qa-lead at story creation.*

- **AC-6**: Suite parity.
  1. On the pre-refactor build, run `./run.sh --headless res://tests/test_runner.tscn`.
  2. Record the check count. Confirm zero failures. The AC states 952 checks.
  3. Apply the refactor.
  4. Run the same command again. Confirm the count equals the before count plus the
     new suite lines, and failures are zero.
  - Pass condition: zero failures on both runs, and every added check is one a
    story 001–003 test registered.

- **AC-8**: The world renders identically. *Deferred — needs a build run.*
  1. On the pre-refactor build, capture the world from a fixed scene and state.
     Save it as `production/qa/evidence/sprite-library-before-<run-date>.png`.
  2. Apply the refactor.
  3. Capture the same scene and state. Save it as
     `production/qa/evidence/sprite-library-after-<run-date>.png`.
  4. Compare the two images. Confirm they are pixel-identical.
  5. Get lead sign-off. Retain both images and the two suite outputs.
  - Pass condition: zero differing pixels, plus a signed evidence file.

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Two retained captures in `production/qa/evidence/`
- Sign-off in `production/qa/evidence/sprite-library-evidence.md`
- The two suite outputs, with their check counts

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/sprite-library/story-001-sprite-record-and-anchor-table.md`,
  `production/epics/sprite-library/story-002-validation-and-prop-identity.md`,
  `production/epics/sprite-library/story-003-the-20-21-seam.md`
- Unlocks: None
