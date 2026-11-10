# Story 003: Quiet messages

> **Epic**: Ember & Fang — v1.5 Refinement
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-11-10

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.5 scope", item 1
**Requirement**: Brief MVP feature 1 (quieter messages)

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: HIGH
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

---

## Acceptance Criteria

- [ ] Clearing a night shows no banner. The salvage and slot toasts still appear, so nothing the player acts on is lost.
- [ ] Starting a day shows no "DAY N" banner; the HUD carries the day/night state.
- [ ] The intermission between waves shows no banner and no repair toast; the wave pips and the repair prompt carry it.
- [ ] The wave-start banner stays, drawn compact — no full-width band, title at glyph scale 1 — and lives 2.0 s.
- [ ] Event toasts keep the bottom-centre stack of at most three, draw without their translucent panel, and use a default life about 30% shorter than today's 3.0 s.
- [ ] No new game state is introduced: every removed call is a `show_banner` / `toast` call site in `waves.gd` or `game.gd`.
- [ ] `show_banner`'s `emphasis` path is reduced to the wave case once the emphasis-1 callers are gone; no dead branch is left behind.
- [ ] Retained screenshots in `production/qa/evidence/story-003-quiet-messages/` show a day transition and an intermission with no banner and no toast.

---

## Implementation Notes

- `night_cleared()` calls `show_banner("SUNRISE", …, 4.0, 1)` and `begin_day()` calls `show_banner("DAY %d", …, 3.5)`; those are the two flashes the player reported.
- `WaveRunner.update` shows `A MOMENT TO BREATHE` plus a `REPAIR DEFENSES` toast on every intermission — remove both, keep the 7 s timer.
- The toast panel is the `draw_rect` immediately above `_text` in the toast loop of `FXView._draw`; the banner bands are the two `draw_rect` calls in the banner block.
- The bitmap font is integer-scaled and scale 1 is the floor, so "smaller" means fewer panels and shorter lives, not smaller glyphs.

---

## Out of Scope

- Removing the HUD, the wave pips or the repair prompt.
- Changing banner or toast wording where it survives.
- Rebalancing the 7 s intermission timer (story 002 owns wave timing).

---

## Files

- `scripts/ui/fx_view.gd` — toast panel removed, single compact banner path, no full-width band
- `scripts/core/game.gd` — SUNRISE, DAY 1 and DAY N banners deleted; `show_banner` loses `emphasis`; toast default 2.1 s
- `scripts/core/waves.gd` — intermission banner and repair toast removed; wave banner 2.0 s
- `scripts/core/enemies.gd` — Widow banner drops the emphasis argument
- `scripts/autoload/debug.gd` — emphasis argument dropped, `--intermission` capture flag added (deviates: verification aid)
- `tests/unit/quiet_messages_test.gd` — 7 test functions, 19 checks
- `tests/test_runner.gd` — `_test_quiet_messages()` wired

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: retained screenshots of a day transition and an intermission, plus a note in the story that no banner fires at either point.

---

## Dependencies

- Depends on: None
- Unlocks: `story-005-v1-5-sweep.md`

---

## Completion Notes

**Completed**: 2026-11-10
**Criteria**: 8/8 passing
**Deviations**: `scripts/core/enemies.gd` and `scripts/autoload/debug.gd` changed outside the original list — the first to drop the Widow banner's emphasis argument, the second the same plus a `--intermission` capture flag so the intermission could be reached unattended.
**Test Evidence**: `tests/unit/quiet_messages_test.gd` — suite green, 932 checks, 0 failures. Screenshots `production/qa/evidence/story-003-quiet-messages/01-day-transition.png` and `02-intermission.png`: no banner band and no repair toast at either point, and the surviving toast draws without its panel.
**Reviewed by**: self, no independent review
