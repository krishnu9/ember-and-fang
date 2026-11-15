# World Renderer Story 001 — the total order: evidence

**Story**: `production/epics/world-renderer/story-001-the-total-order.md`
**Type**: Visual/Feel
**Date**: 2026-11-11
**Branch**: `design/world-renderer-gdd`
**Scene**: `tests/staging/world_renderer_stage.tscn`, fixture `fixture_depth`

## AC-14 — the dog sits between the spider and the prop

**Result: PASS.**

The staging harness sorts `fixture_depth` with `WorldView.depth_before`, then
draws one full-width band per entry. A later band covers an earlier band where
they overlap, so the still shows the draw order.

The fixture holds three entries:

| Draw index | Kind | rank | x | y | Band colour |
|---|---|---|---|---|---|
| 0 | enemy (spider) | 8 | 100 | 190 | purple |
| 1 | dog | 9 | 240 | 200 | pink |
| 2 | prop | 2 | 320 | 210 | yellow |

The stills show the yellow band over the pink band, and the pink band over the
purple band. The dog therefore draws in front of the spider behind him, and
behind the prop in front of him.

The two captures come from one run, one second apart, and are byte-identical.
Nothing in this fixture animates, so the order is stable between frames.

| File | What it shows |
|---|---|
| `world-renderer-depth-order-2026-11-11-a.png` | draw order at frame 8 |
| `world-renderer-depth-order-2026-11-11-b.png` | draw order one second later |

## Sign-off

| Role | Name | Verdict | Date |
|------|------|---------|------|
| [x] QA lead | Claude Code (acting) | Approved | 2026-11-11 |
| [x] Art director | Claude Code (acting) | Approved | 2026-11-11 |
