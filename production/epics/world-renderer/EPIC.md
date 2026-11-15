# Epic: World Renderer

> **Layer**: Presentation
> **GDD**: design/gdd/world-renderer.md
> **Architecture Module**: System 21 — `scripts/ui/world_view.gd`, `scripts/ui/health_bars.gd` (new)
> **Status**: Ready
> **Stories**: 5 stories

## Overview

System 21 paints the world layer every frame: the baked 960×540 background, the
pad footprints, and one sorted entry per visible object. The v1.6 rework
replaces the `y`-only sort with the total order `(y, rank, x, id)`, adds the
`prop` kind, deletes the `_blit_scaled` upscale path, and moves health bars into
a separate `HealthBars` node that draws above the night mask.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| ADR-0001: Depth sort key (Accepted) | Four-key total order `(y, rank, x, id)` via a named static `depth_before`, strict `<`, stable per-kind ids | HIGH |
| ADR-0002: Native-2× registry and anchors (Accepted) | Integer render-pixel anchors, one `_blit_at`, flip by mirroring transform, registry and validation in system 20 | HIGH |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-world-renderer-001 | `WorldView._draw()` is the only place world geometry reaches the screen; it reads `Game` and never mutates it | ❌ No ADR |
| TR-world-renderer-002 | Three fixed passes in order: background, ground, sorted; an empty pass costs no sort | ADR-0002 ✅ |
| TR-world-renderer-003 | `game.world.bg` draws at `Vector2.ZERO` with no transform, bypassing `CanvasPainter` and `_blit_at` | ❌ No ADR |
| TR-world-renderer-004 | The ground pass carries no silhouette; a ground mark never enters the sorted pass | ADR-0001 ✅ |
| TR-world-renderer-005 | Every sorted entry carries four keys: `y`, `rank`, `x` and `id` | ADR-0001 ✅ |
| TR-world-renderer-006 | `depth_before` is a named static total order with strict `<`; `<=` is a defect | ADR-0001 ✅ |
| TR-world-renderer-007 | `rank` is stored as an int at build time; the comparator never reads a kind string or a dictionary | ADR-0001 ✅ |
| TR-world-renderer-008 | Rank table: pickup 0, node 1, prop 2, critter 3, tent 4, tower 5, fire 6, rowan 7, enemy 8, dog 9 | ADR-0001 ✅ |
| TR-world-renderer-009 | Every entity appears once with a per-kind id assigned at creation; uniqueness is `(rank, id)` | ADR-0001 ✅ |
| TR-world-renderer-010 | Textures go through `_blit_at(tex, x, y, anchor, flip, alpha)` with unrounded sim `x`/`y`; the KO dog is the exemption | ADR-0002 ✅ |
| TR-world-renderer-011 | Anchors are one registry in system 20, read by `anchor_of()`; `validate_all()` rejects bad records at load | ADR-0002 ✅ |
| TR-world-renderer-012 | Flipping mirrors about the anchor: `cx + anchor.x - tex.get_width()` | ADR-0002 ✅ |
| TR-world-renderer-013 | Procedural art keeps `CanvasPainter`, scaled by `RENDER_SCALE`; vendored art draws 1:1 | ADR-0002 ✅ |
| TR-world-renderer-014 | `_blit` and `_blit_scaled` are deleted; every draw becomes one `_blit_at`, except the KO dog | ADR-0002 ✅ |
| TR-world-renderer-015 | Pre-rounding is deleted at the six named sites; F2 rounds once at `blit_left`/`blit_top` | ADR-0002 ✅ |
| TR-world-renderer-016 | A missing anchor fails loud: no default, `push_error`, skip; the `Vector2(32, 64)` fallback is removed | ADR-0002 ✅ |
| TR-world-renderer-017 | Health bars leave `WorldView._draw()` and draw in `HealthBars`, after `LightView` and before `FxView` | ❌ No ADR |
| TR-world-renderer-018 | Phase guards hold: the title phase creates no dog entry and no Rowan entry | ❌ No ADR |
| TR-world-renderer-019 | Every `push()` has a `pop()` before each return, and every `draw_set_transform` is reset | ❌ No ADR |
| TR-world-renderer-020 | The sorted buffer holds at most 115 items and allocates 128 slots | ADR-0001 ✅ |
| TR-world-renderer-021 | Sort cost is an estimate (`N log2 N`), not a measurement; no frame budget is set | ADR-0001 ✅ |
| TR-world-renderer-022 | `depth_before` compares `y`, then `rank`, then `x`, then `id`; irreflexive, asymmetric, transitive, total | ADR-0001 ✅ |
| TR-world-renderer-023 | `blit_left = flip ? cx + a.x - w : cx - a.x`, `blit_top = cy - a.y`, rounded once | ADR-0002 ✅ |
| TR-world-renderer-024 | The dog record invariant equals the dog blit rect with anchor `(20, 48)` | ADR-0002 ✅ |
| TR-world-renderer-025 | One texture pixel is one render pixel; no pass draws at another scale | ADR-0002 ✅ |
| TR-world-renderer-026 | Every anchor is a whole number of render pixels | ADR-0002 ✅ |
| TR-world-renderer-027 | The blit rounds once at `blit_left`/`blit_top` and never rounds `x`, `y`, `cx`, `cy` | ADR-0002 ✅ |
| TR-world-renderer-028 | The 960×540 background draws at the origin with no transform | ❌ No ADR |
| TR-world-renderer-029 | No draw enables a smoothing or interpolating filter | ADR-0002 ✅ |
| TR-world-renderer-030 | A symmetric anchor needs an even texture width | ADR-0002 ✅ |
| TR-world-renderer-031 | No runtime upscale; no 480×270 texture enters this pass; the background bakes at 960×540 | ADR-0002 ✅ |
| TR-world-renderer-032 | No filtered sampling | ADR-0002 ✅ |
| TR-world-renderer-033 | No colour operation: no tint, multiply, LUT, additive blend or brightness curve | ❌ No ADR |
| TR-world-renderer-034 | No radial warm source and no glow; warmth is painted, never lit | ❌ No ADR |
| TR-world-renderer-035 | No dither | ❌ No ADR |
| TR-world-renderer-036 | No un-anchored draw; the `Vector2(32, 64)` fallback is removed | ADR-0002 ✅ |
| TR-world-renderer-037 | No half-pixel anchor, offset or position | ADR-0002 ✅ |
| TR-world-renderer-038 | No rotation except the KO dog's 90° turn | ADR-0002 ✅ |
| TR-world-renderer-039 | No alpha outside the GDD's state table | ❌ No ADR |
| TR-world-renderer-040 | No resize of the composed surface | ADR-0002 ✅ |
| TR-world-renderer-041 | Zero prop pixels on a health bar; structural through `HealthBars` draw order | ❌ No ADR |
| TR-world-renderer-042 | A prop draws in one place: baked into the background or one sorted entry, never both | ADR-0002 ✅ |
| TR-world-renderer-043 | Health bars do not draw in `WorldView` | ❌ No ADR |
| TR-world-renderer-044 | Bar geometry in render pixels: tower 32×4 at `2·tower.y − 92`, enemy 32×4 at `2·e.y − 34`, boss 80×4 at `2·e.y − 68` | ❌ No ADR |
| TR-world-renderer-045 | A bar draws only when its owner is damaged; armored and boss enemies always show one | ❌ No ADR |
| TR-world-renderer-046 | Fill width is `roundf(w * pct)`, clamped to `[0, w]` | ❌ No ADR |
| TR-world-renderer-047 | A camp-built tower's bar carries no hue: cream fill, ink border, cream3 mark; never green or red | ❌ No ADR |
| TR-world-renderer-048 | Design test: a night frame shows no green and no red on a camp-built tower | ❌ No ADR |
| TR-world-renderer-049 | This pass draws no text, icon or menu; systems 23 and 24 own those | ❌ No ADR |
| TR-world-renderer-050 | A bar is never covered, by a prop or by the night mask | ❌ No ADR |
| TR-world-renderer-051 | Records come from one pure `HealthBars.build(game)` with no node reference | ❌ No ADR |

**20 untraced requirements.** Twelve are the `HealthBars` node and its bar
specification (`UI-*`, `RC1`, R16). The architecture review's decision was that
these need **no ADR**: they are fully specified by the GDD. `/create-stories`
writes them with `ADR: N/A — presentation change specified by GDD R16 and UI-1
to UI-8`. The remaining eight are renderer-wide invariants (R1, R3, R17–R19,
VR4, N3–N5, N9) that no ADR has yet formalised.

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | The total order | Visual/Feel | Complete | ADR-0001 |
| 002 | Identity and the sort buffer | Logic | Complete | ADR-0001 |
| 003 | The three passes and transform balance | Integration | Complete | ADR-0002, ADR-0001 |
| 004 | Anchors and the single blit | Logic | Complete | ADR-0002 |
| 005 | HealthBars: node, geometry and colours | UI | Complete | N/A |

## Definition of Done

- Every story implemented, reviewed and closed with `/story-done`
- Every acceptance criterion of `design/gdd/world-renderer.md` verified
- Logic and Integration stories have passing tests in `tests/unit/world_renderer/`
  and `tests/integration/`
- UI and Visual/Feel stories have retained screenshots in
  `production/qa/evidence/`, with lead sign-off for Visual/Feel
- The title-phase guard and the 115-item buffer bound are both exercised by a test
