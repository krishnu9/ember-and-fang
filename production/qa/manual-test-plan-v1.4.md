# Manual Test Plan — v1.4 Merchant and Free Slots

**Build**: working tree of `v1.2-cycles` (uncommitted), Godot 4.7
**Date**: 2026-11-09
**Tester**: human — this plan is for hands-on verification; the automated side
(834 checks, balance sweep) is covered in `production/qa/smoke-v1.4-2026-11-09.md`.
**Where results go**: fill the log at the bottom and file screenshots under
`production/qa/evidence/manual-v1.4-2026-11-09/`.

## 0. Setup

```bash
./run.sh
```

Each case that needs a special start uses a debug flag through `./run.sh -- …`.
Quit the running game before launching a targeted case.

### Debug start flags (verified in `scripts/autoload/debug.gd`)

| Flag | Purpose |
|---|---|
| `--auto-start` | Skip the title screen and begin day 1 |
| `--day=5` | Start on a specific night |
| `--cycle=2` | Start in a later cycle (checkpoint is captured) |
| `--phase=night` / `dusk` / `dawn` | Jump to that phase |
| `--marks=cinder_fang:2,guard:1` | Seed marks at boot |
| `--placing` | Enter placement mode on boot, dog on a marked spot |
| `--salvage` | Build a tower, open its menu and salvage it on boot |
| `--buy-mark` | Buy the first daily offer on boot |
| `--hold-gather` | Stand the dog at a wood node with `E` held |
| `--drop-demo` | Kill crawlers through the loot table until wood drops |
| `--rowan=gather` / `fortify` / `scout` / `rest` | Assign Rowan's order at boot |
| `--resources=200` | Grant all resources |
| `--build=arrow:2,brazier:1` | Pre-build towers on free build spots |
| `--open-menu=camp` / `merchant` / `marks` / `trades` / `pad` / `rowan` | Open a menu at boot |
| `--widow-gift` | Take the cycle's free Widow signature |
| `--tutorial` | Force the first-run tutorial |
| `--paused` | Boot paused |
| `--capture=path --frames=N [--keep-open]` | Screenshot after N frames |

### Controls (verified in `scripts/autoload/input_setup.gd`)

| Input | Action |
|---|---|
| `WASD` / arrows | Move |
| `E` | Gather (tap once, hold to chain); interact with Rowan, marked ground, tent, fire |
| `B` | Toggle placement mode (day/dusk only) |
| `Esc` | Close a menu; cancel placement; pause |
| `J` / `K` / LMB | Bite |
| `Space` / `Shift` | Dash |
| `Q` | Bark |
| `R` | Eat a berry |

## 1. Free slot placement (item 1, stories 002–003)

**Case 1.1 — no empty pads.** Launch with `./run.sh`. Expected: the camp has no
outlined pads anywhere; the HUD reads `SLOTS AVAILABLE — 2`.

**Case 1.2 — placement mode.** Press `B` in daylight. Expected: pulsing gold
rings appear on buildable ground, the ring under the dog is brighter, and
pressing `B` or `Esc` again clears them. During the night `B` does nothing.

**Case 1.3 — build on chosen ground.** Walk to a ring, press `E`. Expected: the
tower menu opens; buying a tower places it on that ring, and the ring becomes a
real tower. `SLOTS AVAILABLE` drops by one.

**Case 1.4 — off-limits ground.** Walk to a lane, the tent, the campfire or a
resource node and press `B` then `E`. Expected: no ring appears in those places,
and no menu opens.

**Case 1.5 — salvage returns the slot.** `./run.sh -- --auto-start --build=arrow`
then press `E` on the arrow tower and choose `SALVAGE`. Expected: the tower and
its pad disappear, the slot count rises, and the menu closes.

## 2. Rowan at a real node (item 2, story 005)

**Case 2.1 — he walks to a node.** `./run.sh -- --auto-start --rowan=gather`.
Expected: Rowan walks to a wood or stone node and works it; he does not stop in
open ground.

**Case 2.2 — the node is not spent.** While Rowan works, gather the same node.
Expected: the node still has charges for the player and pays out normally.

**Case 2.3 — depleted target mid-walk.** `./run.sh -- --auto-start --rowan=gather`,
then gather the node he is heading to before he arrives. Expected: he re-targets
another node instead of standing on an empty one.

## 3. Hold to gather (item 3, story 006)

**Case 3.1 — a tap is one swing.** Tap `E` beside a wood node. Expected: exactly
one swing, then idle.

**Case 3.2 — holding chains swings.** `./run.sh -- --auto-start --hold-gather`.
Expected: swings repeat without further presses until the node depletes, then
stop. The resource counter rises by the node's full amount.

**Case 3.3 — release stops it.** Hold `E`, release mid-node. Expected: the chain
stops after the current swing and does not resume until `E` is pressed again.

**Case 3.4 — other interactions do not re-fire.** Hold `E` at the tent or at
Rowan. Expected: the menu opens once and does not reopen as the key stays down.

## 4. Battle drops and night repair (item 4, story 007)

**Case 4.1 — drops appear.** `./run.sh -- --auto-start --phase=night`. Kill
enemies near the campfire. Expected: berries, herbs, the occasional log and the
occasional stone appear where they died and fade after ~18 s.

**Case 4.2 — wood is collectable.** Walk over a log. Expected: `+1 WOOD` and the
wood counter rises.

**Case 4.3 — repair from the night's dead.** `./run.sh -- --auto-start
--break-defense --phase=night --resources=0`, then collect drops and press `E` on
the broken tower. Expected: with enough wood/stone the `REBUILD` option is
affordable and the tower returns; with too little it is refused.

**Case 4.4 — drops die at dawn.** Leave drops on the field through dawn.
Expected: none survive into the day.

## 5. The merchant (item 5, story 003)

**Case 5.1 — the tent is the trading post.** `./run.sh -- --auto-start`, `E` at
the tent. Expected: a root menu with `CAMP UPGRADES`, `FANG MARKS`, `TRADE`,
`LEAVE`; each opens its own screen and has a back row.

**Case 5.2 — three offers, one purchase.** Open `FANG MARKS`. Expected: exactly
three offers with berry/herb prices. Buy one: it is applied to the tray, the
day's lock engages and every offer row says it is spent. `LEAVE`, reopen, quit to
the title and resume — the lock and the same three offers are still there.

**Case 5.3 — next day, new offers.** Play through to dawn. Expected: a fresh
three-offer row and one purchase available again.

**Case 5.4 — trades.** Open `TRADE` and run `HERBS FOR WOOD`. Expected: 2 herbs
spent, 5 wood gained, repeatable.

**Case 5.5 — no forced draft.** Clear any night. Expected: dawn comes and goes
without a modal; the day starts in play.

## 6. Widow signature (item 6, story 004)

**Case 6.1 — free on first kill.** Kill the Widow on night 5 of cycle 1.
Expected: `THE WIDOW IS SLAIN!`, a signature mark appears in the tray for free,
and no merchant purchase was needed.

**Case 6.2 — once per cycle.** Re-kill her in the same cycle (debug `--enrage`).
Expected: no second signature. A new cycle's first kill grants one again.

## 7. Wave intel (item 7, story 008)

**Case 7.1 — the banner hides counts.** Play into nightfall.
Expected: `WAVE 1` plus a mood line such as `SOMETHING STIRS IN THE TREELINE`;
no enemy names or numbers. The HUD still shows `WAVE 1/3` and the pips.

**Case 7.2 — the scout report.** Take Rowan's `SCOUT` order during the day.
Expected: a toast and a HUD line reading `SCOUT: N WAVES — <mood>`; still no
enemy composition.

## 8. Save and migration (story 001)

**Case 8.1 — the run survives a reload.** On day 3, with towers on chosen ground,
a mark bought and Rowan on an order, quit to the title and resume. Expected: the
towers stand on the same coordinates, the merchant lock and offers are unchanged,
and no pad is lost.

**Case 8.2 — a v4 save migrates.** Restore a v4-era save (towers by pad index).
Expected: it loads, the towers appear at the legacy anchors, the draft state is
dropped with a warning, and the game continues in day.

## Results log

| Case | Result | Notes | Screenshot |
|---|---|---|---|
| 1.1 | | | |
| 1.2 | | | |
| 1.3 | | | |
| 1.4 | | | |
| 1.5 | | | |
| 2.1 | | | |
| 2.2 | | | |
| 2.3 | | | |
| 3.1 | | | |
| 3.2 | | | |
| 3.3 | | | |
| 3.4 | | | |
| 4.1 | | | |
| 4.2 | | | |
| 4.3 | | | |
| 4.4 | | | |
| 5.1 | | | |
| 5.2 | | | |
| 5.3 | | | |
| 5.4 | | | |
| 5.5 | | | |
| 6.1 | | | |
| 6.2 | | | |
| 7.1 | | | |
| 7.2 | | | |
| 8.1 | | | |
| 8.2 | | | |

Automated coverage already retained for these cases:
`production/qa/evidence/story-002-buildable-ground-and-placement/`,
`story-003-merchant-replaces-draft/`, `story-004-widow-signature-free/`,
`story-005-rowan-node-targeting/`, `story-006-hold-to-gather/`,
`story-007-battle-drops/`, `story-008-wave-flavour/`.
