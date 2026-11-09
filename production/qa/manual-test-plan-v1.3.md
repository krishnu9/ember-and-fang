# Manual Test Plan — v1.3 Fang Marks

**Build**: working tree of `v1.2-cycles` (uncommitted), Godot 4.7
**Date**: 2026-11-09
**Tester**: human — this plan is for hands-on verification; the automated side
(649 checks, balance sweep) is already covered in `production/qa/smoke-2026-11-09.md`.
**Where results go**: fill the log at the bottom and file screenshots under
`production/qa/evidence/manual-2026-11-09/`.

## 0. Setup

The game is already running from this session:

```bash
./run.sh
```

Quit it (Cmd+Q or `Esc` → quit) before launching a targeted case below; each
case that needs a special start uses a debug flag through `./run.sh -- …`.

### Debug start flags (verified in `scripts/autoload/debug.gd`)

| Flag | Purpose |
|---|---|
| `--auto-start` | Skip the title screen and begin day 1 |
| `--day=5` | Start on a specific night |
| `--cycle=2` | Start in a later cycle (checkpoint is captured) |
| `--phase=night` | Jump straight to nightfall |
| `--marks=cinder_fang:2,guard:1` | Seed marks at boot — the fast way to test each mark |
| `--draft` | Open the dawn draft on boot |
| `--resources=200` | Grant all resources |
| `--build=arrow:2,brazier:1` | Pre-build towers at levels |
| `--enrage` | Drop the Widow to phase 2 immediately |
| `--tutorial` | Force the first-run tutorial even on an existing save |
| `--open-menu=camp` / `pad` / `rowan` | Open a menu at boot |
| `--paused` | Boot paused |
| `--capture=path --frames=N [--keep-open]` | Screenshot after N frames |

Example: `./run.sh -- --auto-start --phase=night --day=5 --resources=200 --build=arrow:2,brazier:2`

### Controls (verified in `scripts/autoload/input_setup.gd`)

| Input | Action |
|---|---|
| `WASD` / arrows | Move |
| Hold `E` | Gather; interact with Rowan, pads, tent, campfire |
| `J` / `K` / LMB | Bite |
| `Space` / `Shift` | Dash |
| `Q` | Bark |
| `R` | Eat a berry |
| `1` `2` `3` / click | Take a draft card |
| `X` / click REROLL | Reroll the draft (once per cycle) |
| `Enter` | Confirm; in a draft, takes card 1 |
| Hold `N` | Call nightfall early |
| `Esc` | Pause / close a menu |
| `M` | Mute · `F` fullscreen · `Backspace` skip tutorial |

### Severity (use in the log)

**S1** crash / lost save / cannot progress · **S2** a mark or core loop does not
work · **S3** wrong or unreadable feedback · **S4** cosmetic.

---

## A. Launch and core loop — must pass before anything else

| ID | Steps | Expected |
|---|---|---|
| MT-01 | `./run.sh` on a clean profile | Window opens, title scene, no error dialog; closes cleanly |
| MT-02 | Press `Enter` on the title with no save | Day 1 starts: Sir Pip 95/95, tent and day clock visible, `CYCLE 1 SLOTS 0/2` |
| MT-03 | Walk, gather wood/stone/berries/herbs with `E` | Resources rise, gather animation and sound fire; no stuck inputs |
| MT-04 | Build one tower on a glowing pad (`E`, choose type) | Tower appears, slot count increments, enemies take damage that night |
| MT-05 | Take any night to sunrise | `SUNRISE — NIGHT N SURVIVED`, dawn draft appears (MT-10) |
| MT-06 | Let the tent fall | Game-over banner, then run restarts from the cycle's dawn checkpoint rather than a cold start |
| MT-07 | `Esc` pause → resume; open/close camp menu | Pause freezes the world; menus open and close with no stuck state |
| MT-08 | `--tutorial` on a save that has finished the tutorial | Tutorial prompts appear, target marker shows, `Backspace` skips it |

## B. Dawn draft

| ID | Steps | Expected |
|---|---|---|
| MT-10 | Clear night 1 | Draft is modal: camp dimmed, dawn clock stopped, exactly 3 cards with verb + family colour + description |
| MT-11 | Press `1`, `2`, `3` in turn (separate drafts) | The matching card is taken; the draft closes and the day clock resumes |
| MT-12 | Click a card with the mouse | Same as the matching digit |
| MT-13 | Click REROLL (or `X`) once | All three cards are replaced; gold "REROLL  [X]" control; second `X` does nothing and reads `REROLL USED THIS CYCLE` |
| MT-14 | Press `Enter` in a draft | Card 1 is taken |
| MT-15 | Take a stackable twice (e.g. Cinder Fang on two nights) | HUD tray count goes `x1` → `x2`; card shows the held count; cannot exceed the data cap (Cinder 3) |
| MT-16 | Take a unique (Echo Step, Silk-Sever, Scavenge, all Widow marks) | It never appears again in later drafts that run |
| MT-17 | `./run.sh -- --auto-start --draft --marks=all-owned` (grant all 12 via `--marks=` first) | Draft still opens without error; offers include the defined no-mark option (taking it grants nothing) |
| MT-18 | Screenshot the draft and the tray | Files retained; the tray sits under the resource block and matches the held marks |

## C. Mark effects

Run each case as `./run.sh -- --auto-start --marks=<id>:<stacks>` and observe in
the following night. One mark per run so the cause is unambiguous.

### Bite family

| ID | Mark | Steps | Expected |
|---|---|---|---|
| MT-20 | Cinder Fang ×1 | Bite a crawler, stop attacking | It keeps losing HP for ~3 s (4 dps), ember particles; a second bite refreshes the burn, it does not stack duration beyond refresh |
| MT-21 | Wide Fang ×1 | Bite into a pair of adjacent crawlers | Both take damage (8 reach, 0.35 rad arc); the visible arc is wider than the bare bite |
| MT-22 | Red Tooth ×2 | Take a hit, then bite repeatedly | HP recovers by ~15% of bite damage per stack; no heal when you miss |

### Dash family

| ID | Mark | Steps | Expected |
|---|---|---|---|
| MT-23 | Thorncoat ×2 | Let a crawler hit you | The attacker takes 7 damage per stack (14), with a thorn flash |
| MT-24 | Echo Step | Dash through a crawler, stand still | ~0.3 s later a second strike lands at the dash origin for 60% damage in a 24 radius |
| MT-25 | Silk-Sever | Get webbed by the Widow (`--day=5 --phase=night --build=arrow:2` and wait), then dash | The web breaks at once; without the mark it holds ~3 s, with it webs are cut to 1 s |

### Survival family

| ID | Mark | Steps | Expected |
|---|---|---|---|
| MT-26 | Guard ×1 and ×2 | Stand still until the brace cue, take a hit; then repeat while moving | While still, damage is reduced 25% per stack (50% at 2); moving removes the reduction |
| MT-27 | Regrow ×1 and ×2 | Eat a berry from low HP; then watch HP during the day | Berry heals 20 + 10 per stack; daylight regeneration is visible (0.35/s per stack) |
| MT-28 | Scavenge | Kill enemies at range and stay put | Drops within 48 px drift toward you at ~90 px/s and are picked up at ~6 px |

## D. Widow signatures, cycles, checkpoints

| ID | Steps | Expected |
|---|---|---|
| MT-40 | `--day=5 --phase=night --resources=200 --build=arrow:2,brazier:2`, kill the Widow with no Widow mark held | That night's dawn draft contains **one of her three signatures** in place of a normal card; taking it grants the mark |
| MT-41 | Finish cycle 1 (survive night 5, take the signature), continue into cycle 2 | At rollover the non-Widow marks reset; the Widow signature is still in the tray; HUD shows cycle 2 |
| MT-42 | Mid-cycle, take two marks, then lose the tent (`--break-defense` helps) | You wake at that cycle's dawn **holding the marks you had taken**; the replayed nights do not offer a second draft for nights already drafted |
| MT-43 | Kill the Widow, lose the tent in the same cycle, replay night 5 | The claim is re-earnable after the rewind; the signature can be offered again |
| MT-44 | Hold all three Widow signatures in cycle 2 and kill the Widow again | Draft falls back cleanly (no duplicate signature, no empty draft) |

## E. HUD, save and resume

| ID | Steps | Expected |
|---|---|---|
| MT-50 | Resolve a draft, quit the app, relaunch | Title screen; `Enter` resumes the run with the same marks and tray counts |
| MT-51 | On the title with a save, press `E` | Save is cleared and a fresh run starts with an empty tray |
| MT-52 | During night, confirm the tray does not cover the ability bar or clock | Readable at the window's default size and fullscreen (`F`) |
| MT-53 | Reroll a draft, then quit and resume before resolving | The reroll is still spent after resume |
| MT-54 | Take a mark, lose the tent, quit, relaunch | The checkpoint resume keeps the mark state (save v4 round-trip) |

## F. Regression (v1.2 behaviour must survive)

| ID | Steps | Expected |
|---|---|---|
| MT-60 | Build all four tower types and upgrade one to L3 | Costs, salvage at 50%, repair during night still behave as before |
| MT-61 | Give Rowan each of his four orders | Orders resolve at the target without errors |
| MT-62 | Reach the Widow without Fang Marks and fight her normally | Burn from the brazier still ticks; the fight is winnable but hard (this is the measured 96%-clear fight, not a pushover) |
| MT-63 | Watch a long night on the default window size | No frame-time hitches beyond the known baseline; audio does not stutter |
| MT-64 | Play 10 minutes without marks | Core loop is unchanged: gather → build → defend → sunrise |

## G. Exploratory session (30 minutes, unscripted)

Play a normal run pretending you have never seen a draft. While playing, note:

1. Did you understand what each card does from the card alone? Which one was
   ambiguous?
2. Did a mark change how you played, or was it only a damage number?
3. Did the draft interrupt the pacing, or feel like a reward?
4. The first moment you were unsure what to do.
5. Where you quit, and why.

Do not rate the game out of ten; describe what happened.

---

## Results log

| Case | Result | Notes (what happened, screenshot name) |
|---|---|---|
| MT-01 | | |
| MT-02 | | |
| MT-03 | | |
| MT-05 | | |
| MT-10 | | |
| MT-11 | | |
| MT-13 | | |
| MT-15 | | |
| MT-20 | | |
| MT-21 | | |
| MT-22 | | |
| MT-23 | | |
| MT-24 | | |
| MT-25 | | |
| MT-26 | | |
| MT-27 | | |
| MT-28 | | |
| MT-40 | | |
| MT-41 | | |
| MT-42 | | |
| MT-50 | | |
| MT-51 | | |
| MT-60 | | |
| MT-62 | | |

**Verdict**: [ ] Ready for playtest · [ ] Blocked — list S1/S2 findings below

**Findings** (S1/S2 stop the pass):
- `[case]` — expected … — actual … — severity …

**Known issues to ignore** (already recorded, do not re-report):
- 6 ObjectDB instances leaked at exit (see `smoke-2026-11-09.md`).
- Audio is synthesized and may be quiet.
- No meta-progression; a lost run restarts from its cycle checkpoint.
