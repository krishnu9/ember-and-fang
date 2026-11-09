# Story 006 — Fang Marks UI evidence

**Date**: 2026-11-09
**Build**: `./run.sh` (Godot 4.7, GL Compatibility), branch `v1.2-cycles`
**Story**: `production/epics/fang-marks/story-006-draft-cards-and-hud-tray.md`

## What was captured

| File | Command | What it shows |
|---|---|---|
| `v1.3-draft-row.png` | `./run.sh -- --auto-start --draft --capture=… --frames=45` | The dawn draft: three 138×128 cards, family bar and label, verb, wrapped description, held/cap counter and a numbered TAKE key. The reroll control sits below the row. |
| `v1.3-mark-tray.png` | `./run.sh -- --auto-start --marks=cinder_fang:2,red_tooth:1,echo_step:1,guard:1,widows_kiss:1 --capture=… --frames=45` | The HUD tray under the resource block: two family-coloured columns with short names and stack counts. It does not overlap the resource panel or the ability bar. |

## Run result

Both captures are windowed launches of the real game (not headless), taken
after 45 rendered frames. The draft dims the camp and suppresses the interaction
prompt, toasts and banner, which were unreadable behind the cards at 480×270.
The tray reads at a glance and leaves the left camp block and bottom ability bar
untouched.

## How the state was reached

`--draft` is a debug boot flag added by this story. It calls the same
`Game.open_draft()` that `night_cleared()` calls when a night is survived —
there is one draft path, not a capture-only renderer. The after-night trigger
itself is driven in `tests/unit/draft_flow_test.gd`, which runs a night to
`night_cleared()` and asserts the draft opens, freezes the dawn clock and
resolves. The screenshots prove the rendering; the integration test proves the
state is reachable by play.

## Notes

- Card text wraps at 124 px against the bitmap font's 6 px advance.
- The no-mark offer renders as a card (`NO MARK` / `PASS`) so the row never
  shrinks.
- A reroll already used this cycle replaces the button with `REROLL USED THIS
  CYCLE` rather than hiding the space.
