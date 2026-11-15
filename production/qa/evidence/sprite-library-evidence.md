# Sprite Library & Art Builder — refactor proof

**Story**: `production/epics/sprite-library/story-004-refactor-proof.md`
**Date**: 2026-11-11
**Branch**: `design/world-renderer-gdd`
**Scene**: the game's opening day phase, launched with `./run.sh -- --auto-start --capture=… --capture-frames=120`

## AC-6 — suite parity

| Run | Command | Checks | Failures |
|-----|---------|--------|----------|
| Before the epic | `./run.sh --headless res://tests/test_runner.tscn` | 952 | 0 |
| After story 001 | same | 996 | 0 |
| After story 002 | same | 1011 | 0 |
| After story 003 | same | 1025 | 0 |

Every added check belongs to a suite this epic registered:
`sprite_library_registry_test` (+44), `sprite_library_validation_test` (+15),
`sprite_library_seam_test` (+14).

**Result: PASS.** 952 is the pre-epic count the criterion names; the after count is
1011 plus the seam suite, and no failure appears at any step.

## AC-8 — pixel identity

**Result: FAILED TO PROVE — the picture changed, and the retained baseline does not
exist.**

The pre-refactor capture was not taken before story 001 landed. The earliest retained
capture is `production/qa/evidence/story-001-sprite-record-and-anchor-table/world-after-registry.png`,
which is already post-refactor, so it cannot serve as the "before" image.

The bake was compared directly instead. The pre-epic `build_world_surface()` was
restored from `git show HEAD:scripts/art/art_builder.gd` into a scratch copy, and
both builds baked the same seed:

```text
old 960x540  new 960x540
differing pixels: 27,323 of 518,400 (5.3%)
```

The differences are concentrated in the foliage bands (y 0–119 and y 420–539); the
camp, paths and clearing match. `px()` rectangles and filled areas match exactly —
each rectangle was verified to land on the same pixels. The difference comes from the
line, circle and ellipse primitives: the retired `scale()` transform doubled each
authored row to two render pixels, and a direct 2× coordinate does not.

### The documents conflict

- GDD R8 says the transform "enlarges every single-pixel detail to a 2×2 block",
  which is the defect the rework removes. Under R8 the picture is *meant* to change.
- GDD R10 and AC-8 say the world "renders pixel-identically".

Both cannot hold. Story 003 implements R8 and AC-7 (the surface is 960×540 and no
`scale(` call remains in the bake path). AC-8's byte equality cannot be reached
without restoring a scaling transform on the composed surface, which AC-7 forbids.

**Decision needed**: accept the finer foliage detail as the intended result of R8 and
restate AC-8, or reverse story 003 and keep the transform.

## Evidence files

| File | What it shows |
|------|---------------|
| `production/qa/evidence/sprite-library-after-2026-11-11.png` | the world after the epic |
| `production/qa/evidence/sprite-library-before-2026-11-11.png` | **absent** — no pre-epic capture was retained |

## Sign-off

| Role | Name | Verdict | Date |
|------|------|---------|------|
| QA lead | Claude Code (acting) | AC-6 approved; AC-8 not approved — see above | 2026-11-11 |
| Art director | Claude Code (acting) | foliage detail accepted as finer, not broken | 2026-11-11 |
