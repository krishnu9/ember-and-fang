# ADR-0005: Endless Mode Seam

## Status

Accepted by the user, 2026-12-23.

## Date

2026-12-23. Based on a technical-director review of the code at `b76fa90`;
nothing was run.

## Context

The Long Night must reuse the game without changing campaign behaviour. The code
assumes one mode: one save file, scaling from `day` and `cycle`, and a dawn after
every night.

## Decision

**1. The run carries its mode.** `start_run(p_mode := "campaign")` sets
`game.mode`. Existing callers are unchanged. Every restart passes the current mode.

**2. A watch is loaded as if it were a night.** `WaveRunner` already calls
`night_cleared()` when its waves run out. In endless it is given five composed
waves and a wave offset, and `night_cleared()` branches to `make_camp()`. So
`finish_dawn()` and `_begin_new_cycle()` are never reached and need no edits.
`day` advances by one on entering camp, after salvage is paid, which keeps the shop's daily limit working.

**3. Camp is a new phase, `"camp"`.** Reusing `"day"` would silently allow
gathering, healing, Rowan's work and the countdown to dusk. A new phase starts
with nothing and must opt in to: placement, interaction (tent, fire, towers),
darkness, HUD, night audio and saving.

**4. Enemy scaling comes from `game.enemy_scale`.** When it is set, `Enemy._init`
uses it instead of the `day`/`cycle` formula. Gate spawns, Widow summons and
splitter children all pass through that constructor, so all are covered. This
replaces the generator draft's optional argument, which summons and children
would have missed.

**5. Endless has its own save file**, `user://emberfang_endless.json`, holding the
same v6 fields plus mode, wave offset, Widow kills, cards and whether the pick
was taken. `best_wave` goes in the existing `emberfang.cfg`.

## Alternatives rejected

| Alternative | Why |
|---|---|
| Save schema v7 holding both runs | An older build refuses v7, then overwrites the file on Enter |
| A separate `EndlessGame` class | Duplicates most of `game.gd` |
| Editing `_begin_new_cycle()` | Risks the campaign's balance and tests |

## Where the code branches

Lines in `scripts/core/game.gd` unless named.

| Place | Endless behaviour |
|---|---|
| 187, 128 | Set and reset mode, offset and scale |
| 200, 1486 | Last Daylight length |
| 282 | Tier cap from Widow kills |
| 383, 743 | Allow building and camp interaction |
| 553-568, 593 | Title, game over and pause |
| 694, 711 | Holding N in camp calls a new `leave_camp()`; `begin_dusk` and `begin_night` refuse other phases |
| 884 | No critter respawn after Last Daylight |
| 1040 | Load a composed watch; different toast |
| 1058 | Go to camp: collect drops, close menus, end the REST bonus, pay salvage, advance `day`, save. No heal, slot award or `best` |
| 1477 | Resume into camp |
| 1591 | Record score, delete endless save |
| 1931, 2464 | Preview line; darkness |
| `waves.gd` `start_wave` | Set `enemy_scale` and the global wave number; no "THE FINAL WAVE" |
| `waves.gd` 180-190 | Write the record after every cleared wave, not only the last |
| `enemy.gd` 54 | Use `enemy_scale` |
| `save_game.gd` 53-62 | Path by mode; in endless save **only** in camp and refuse day and dawn, because `start_run` and the shop save during the day |
| `fx_view.gd` 46, 384-407, 639, 670; `light_view.gd` 77 | HUD, title, end screen; treeline eyes stay off at camp |

Rowan and the shop also check the phase; Rowan standing at camp is display only.

## Consequences

- The campaign path is testable as unchanged: its suite must pass untouched.
- `game.gd`, already 2,481 lines, grows. Composition and scaling live in a new
  file, `scripts/core/endless.gd`, as functions that need no `Game`.
- ADR-0003 (seeded random streams) is not required. Shape choice uses its own
  local generator, as the shop's offers already do.

## Performance

Two costs grow with spider count: the pairwise separation check in `enemies.gd`
and one light hole per spider. **Gate spawns wait while 40 spiders are alive;
Widow summons are skipped at 50.** Splitter children always appear. Spawns are
delayed, never dropped.

The browser build has not been measured, and this checkout has no
`export_presets.cfg`. Both must be sorted out before tuning crowd sizes.

## Validation

1. Campaign suite passes with no test edited.
2. A crawler from a gate, a summon and a splitter child at wave 30 all use wave
   30's multipliers (before the existing 0.8 minion factor).
3. Save isolation: `endless-run-rules.md` criteria 5 to 7.
4. A 50-spider scene is profiled in a browser.
