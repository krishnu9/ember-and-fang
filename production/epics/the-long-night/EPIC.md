# Epic: Ember & Fang v1.8, The Long Night

> **Layer**: Core to Presentation
> **Status**: Active. Design approved by the user 2026-12-23.
> **Design**: `design/gdd/endless-mode-concept.md`, `endless-run-rules.md`, `endless-wave-generator.md`, `design/ux/mode-select.md`
> **Architecture**: `docs/architecture/adr-0005-endless-mode-seam.md`

## Goal

A second mode, chosen from the title, where one night never ends and the score is
waves cleared. Day by Day plays exactly as it does now.

## Build order

Riskiest parts come first. Sizes are relative.

| # | Story | Type | Size | Done when |
|---|---|---|---|---|
| 001 | Mode flag and separate saves | Logic | M | Neither mode can alter the other's save; campaign suite passes unedited |
| 002 | Web export preset and browser stress check | Config/Data | S | Preset is in the repository; frame time with 50 spiders is recorded; live limit confirmed or lowered |
| 003 | Wave composer and scaling | Logic | L | Generator criteria pass; summons and children scale correctly |
| 004 | Last Daylight, watches, tent loss, score | Logic | M | A run plays from day to defeat, with wave number, waves cleared and best shown in plain text |
| 005 | Make Camp: actions, cards, salvage, save and resume | Logic | L | Run-rules criteria pass; "HOLD N TO END CAMP" is shown |
| 006 | **You play it: feel check** | Playtest | n/a | You say whether camp feels like a decision, before any tuning |
| 007 | Endless simulator | Config/Data | M | The simulated player can repair, build, buy, pick a card and leave camp |
| 008 | Tuning | Config/Data | M | Sweep targets pass, or the stop rule is reached |
| 009 | Title choice, pause and return to title | UI | M | UX criteria 1 to 6 |
| 010 | HUD, camp look and end screen | Visual/UI | M | Screenshots kept; greyscale check passes |
| 011 | **You play it: final run and report** | Playtest | S | Report written in `production/qa/`; you sign off |

001 to 003 leave the campaign intact but add nothing playable. From 004 the mode
runs behind a debug flag. 009 makes it public. 002 can move, but must come before 008.

## Progress

2026-12-23: 001 to 005 built and reviewed; feel check (006) played by the user.
Start a run with `./run.sh -- --auto-start --mode=endless`; continue a saved one
with `./run.sh -- --mode=endless`.

**Feel check result:** the gift choice mattered. Camp felt like an interruption. The
run ended on wave 9, the Widow, and the loss felt fair. The user chose camp every 5
waves, the Widow every 10, and no pop-up gift menu (2026-12-24).

2026-12-24: 007 and 008 done; all targets pass on fresh seeds
(`production/qa/balance-long-night.md`). Waiting on a second playtest before 009.

**Early reading for 008, before that change** (12 rough simulated runs, not the real sweep): seven died
by wave 9, six of them on wave 9 itself, the first Widow. The other five lasted
50 to 115 waves. So the first Widow is a wall, and after her the curve is too flat.

## Sweep targets (story 008)

Starting targets, 25 seeds, with the simulator's active player:

1. At least 90% of runs reach the first camp; a player who does nothing never does.
2. At least half of runs end between waves 18 and 36.
3. No run reaches wave 100.

**Stop rule:** only the knobs listed in the design documents may change, for at
most 30 candidates. If none passes, you get the closest result and decide. The
v1.7 retune tried 73 candidates and none passed, so the limit is set in advance.

## Conditions

| Item | Effect |
|---|---|
| v1.6 art work | On 2026-12-06 you put this mode after it. On 2026-12-23 you chose to build this first |
| v1.7 balance (blocked) | Does not block building. Accept or fix it before v1.8 ships. If the fix changes towers, economy or marks, repeat 008 |
| Web export preset | Missing here; handled in 002 |

## Scope line

- **In:** the eleven stories, using existing spiders, towers, marks and art.
- **Cut:** rising price curves (38), an endless-only spider (39), spent ember,
  leaderboards, unlocks.
- **If it must shrink:** ship after 009 with the plain HUD. Never cut
  001, 003, 006, or the tuning in 007 and 008.

## Risks

| Risk | Handling |
|---|---|
| Runs never end, or players go broke | HP keeps rising from wave 10; the sweep checks both |
| One mode wipes the other's save | Built and tested first |
| Slow in a browser | Measured second, before tuning crowds |
| Camp feels like an interruption | Your playtest at 006, before tuning |
