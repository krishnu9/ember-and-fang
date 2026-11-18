# ADR-0004: Dog Animation State and the Upright KO

## Status

Proposed

> **Who may move this to `Accepted`: the user, or `technical-director` on the
> user's explicit confirmation.**

## Date

2026-11-19

## Last Verified

2026-11-19

## Revision

2026-11-19 — first version.

## Decision Makers

User (project owner). Claude Code (drafting). No `/architecture-review` run.

## Summary

Sir Pip gains five animations: `attack` (6 frames), `hurt` (4), `bark` (4),
`eat` (4) and `ko` (6), beside the existing `idle` (4) and `run` (6). The dog
owns a dt-driven animation clock and exposes `anim_state()` and
`anim_frame()`; the renderer never derives a dog frame from `game.time`. The
knock-out pose becomes upright `ko_*` art drawn through `_blit_at`, so the
90-degree rotation exemption in ADR-0002 and the world-renderer GDD is retired.

## ADR Dependencies

- **Depends on:** ADR-0002 (the `(20,48)` anchor, the 40x48 cell and the
  `_blit_at` contract), ADR-0001 (the dog's rank and identity in the sort key).
- **Supersedes part of:** ADR-0002's KO rotation exemption, only. The anchor and
  registry rules stay in force.
- **Superseded by:** none.

## Context

The renderer selected the dog frame from `game.time` and a single `moving`
flag. Every action verb was therefore drawn as idle or run, and KO was the idle
frame rotated 90 degrees and drawn outside the shared blit path.

Three problems followed:

1. `game.time` advances while the game is paused, so a paused dog kept breathing
   and a KO'd dog kept its pose clock running.
2. The KO rotation was the only texture draw that bypassed `_blit_at`, so three
   TR rows and two GDD passages carried an explicit exemption for it.
3. New action art had no way to reach the screen without a second frame-selection
   path in the view.

Art delivery adds seven tagged sequences to `tools/aseprite/dog.lua`, all on the
same 40x48 cell and the same `(20,48)` anchor.

## Decision

1. **The dog owns the animation clock.** `Dog` keeps `anim_time` and four action
   timers (`biteTimer`, `hurtTimer`, `barkTimer`, `eatTimer`). They advance only
   in `Dog.update()`, so they freeze exactly when the game pauses.
2. **The view asks for a state and a frame.** `Dog.anim_state()` resolves in a
   fixed priority: `ko` > `hurt` > `attack` > `bark` > `eat` > `run` > `idle`.
   `Dog.anim_frame()` maps the state's own timer onto its own frame count and
   always clamps into range.
3. **The seven sequences are required as a set.** `ArtLibrary` loads them with
   `_seq` and asserts each frame count at boot, because `_seq` stops at the first
   gap in silence.
4. **KO draws upright.** The `ko` sequence uses the shared anchor and
   `_blit_at` at alpha 0.8. No rotation, no direct `draw_texture`, no transform.
5. **The dog palette stays red-free.** The buckler is gold/gold2/ember on every
   frame, including the dropped gear in the KO frames (art bible Section 4).
6. **White hit-flash copies are eager for `idle`, `run` and `hurt`; lazy for the
   action poses; none for `ko`.** `_white` duplicates the source image before
   it repaints, so a white copy can never alter the art it copies.

## Consequences

- Frame selection is deterministic in a paused game and in tests.
- The renderer has one texture path for every actor; the KO exemption in
  ADR-0002, `tr-registry.yaml` and `design/gdd/world-renderer.md` is updated to
  say so.
- `save_game.gd` writes an explicit dog dict, so the new fields are not
  persisted. A save never holds a mid-action pose.
- The first hit taken during an action pose builds that sequence's white copies
  on demand. The cost is one 6-frame copy, once per run.
- The weapon-tier pip is drawn only on `idle` and `run`; every action frame
  carries its own sword art.

## Alternatives Considered

- **Keep frame selection in the view on `game.time`.** Rejected: it keeps the
  pause bug and gives no priority rule.
- **Keep the rotated KO.** Rejected: the art now provides a real downed pose,
  and the rotation is the last reason the view has a private texture path.
- **An `AnimationPlayer` or a `SpriteFrames` resource.** Rejected for now: the
  view draws through a custom blitter and pixel surface, and a node-based
  player would add a second timing system beside `Dog.update`.

## Engine Compatibility

Godot 4.7. `Time.get_ticks_usec()`, `Image.duplicate()` and typed
`Array[Texture2D]` are all within the pinned version. No post-cutoff API is
used.

## Risks

- **Boot cost.** Eager white copies grew from 10 to 14 frames. `ArtLibrary`
  records the measured load time; the action poses build lazily.
- **Sequence drift.** `_seq` stops at the first missing frame in silence. The
  boot assert on all seven counts is the guard.
- **Damage leads the strike.** `try_bite` deals damage on the press, while the
  sword peaks mid-animation. This is unchanged; retiming combat is a separate
  design decision.
- **Dropped-gear brightness.** Gold gear on the ground can outshine the dog. The
  KO frames use gold2 and brown for the dropped metal, with ember only on a
  small edge.

## GDD Requirements Addressed

| GDD | Requirement | How this ADR meets it |
| --- | --- | --- |
| `world-renderer.md` R10 | Every texture draw goes through `_blit_at` | KO now blits upright; no transform path remains |
| `world-renderer.md` R14 | The draw order and per-actor state table | The dog row becomes state-based (`anim_state`) |
| `world-renderer.md` N8 | No rotation | The last rotation is removed |
| `sprite-library.md` R5 | Sequences load by contiguous prefix | Seven dog sequences, counts asserted at boot |
| `art-bible.md` §3 | The ear pair stays intact in every pose | Every action frame is authored clear of the ears |
| `art-bible.md` §4 | No red on anything static | The buckler is gold on every dog frame |

## Related

- `docs/architecture/adr-0002-native-2x-registry-and-anchors.md`
- `design/gdd/world-renderer.md` R10, R14 and the N8 state table
- `design/gdd/sprite-library.md` R5
- `design/art/art-bible.md` Sections 3 and 4
