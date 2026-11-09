# Story 006: Draft cards, HUD tray and retained screenshots

> **Epic**: Ember & Fang — v1.3 Fang Marks
> **Status**: Done
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal tier)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.3 scope", item 6
**Requirement**: TR-FANG-006 (no TR registry at the minimal tier)

**ADR Governing Implementation**: N/A — minimal tier.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: LOW
**Engine Notes**: The HUD is immediate-mode drawing in `FxView` at 480x270 simulation units. The existing `Debug` capture flags (`--capture`, `--frames`, `--phase`, `--open-menu`) are the supported screenshot path.

---

## Acceptance Criteria

- [x] A pending draft draws a card row over a dimmed camp: name, family, verb, one-line description and stack count, readable at 480x270.
- [x] Number keys, confirm and the mouse all resolve a card; a reroll control is shown only while a reroll remains this cycle.
- [x] A HUD tray shows the marks held and their stacks without covering the existing compact blocks.
- [x] Debug flags can open a draft and seed marks at boot, so the state is capturable.
- [x] Retained screenshots of the draft row and the HUD tray exist in `production/qa/evidence/`.
- [x] A run-and-observe pass of the draft is recorded in the story evidence and the state is reached by playing, not by a test-only shortcut.

---

## Implementation Notes

- Reuse `_panel`, `_text`, `_icon` and the palette; no new font or texture generation.
- The card row must not exceed the 480-wide surface: three cards with a 12-unit gutter.
- The no-mark option still renders as a card so the row is never short.

---

## Out of Scope

- Mark balance and the report (story 008).
- Widow signature art beyond the existing one-icon card treatment.

---

## Files

- `scripts/ui/fx_view.gd`
- `scripts/autoload/debug.gd`
- `production/qa/evidence/v1.3-draft-row.png`
- `production/qa/evidence/v1.3-mark-tray.png`
- `production/qa/evidence/story-006-fang-marks-evidence.md`

---

## QA Test Cases

**UI — manual verification**

- **AC-1**: a pending draft shows three cards
  - Setup: `./run.sh -- --auto-start --phase=dawn --draft --capture=...`
  - Verify: three cards, distinct names, family labels, stack text
  - Pass condition: all three readable and no overlap with the HUD blocks
- **AC-3**: the tray shows held marks
  - Setup: `./run.sh -- --auto-start --marks=cinder_fang:2,red_tooth:1 --capture=...`
  - Verify: two entries with stacks
  - Pass condition: the tray is inside the frame and does not cover the resource panel

---

## Test Evidence

**Story Type**: UI
**Required evidence**: the two retained screenshots and the evidence note.
**Status**: [x] Created — `v1.3-draft-row.png` and `v1.3-mark-tray.png` are retained in `production/qa/evidence/`, with the observation and commands in `story-006-fang-marks-evidence.md`. Both are windowed launches of the real game; the after-night transition is driven by `tests/unit/draft_flow_test.gd`.

---

## Dependencies

- Depends on: `story-002`
- Unlocks: `story-008`
