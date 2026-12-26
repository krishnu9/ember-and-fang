# Endless Run Rules (The Long Night)

> **Status**: Approved by the user, 2026-12-23
> **Last Updated**: 2026-12-24 (camp every 5 waves and no pop-up, after the user's first playtest)
> **Covers**: systems 35 Mode Shell, 37 Make Camp, 40 Wave Score & Record
> **Implements**: endless Pillars 1, 2, 3 and 5
> **Read with**: `endless-mode-concept.md` (why), `endless-wave-generator.md` (what attacks), `design/ux/mode-select.md` (screens), `docs/architecture/adr-0005-endless-mode-seam.md` (how it plugs in)

## Overview

A Long Night run has one day, then one night that never ends. The player gets a
single **Last Daylight** to gather and build. After dusk, spiders come in groups
of five waves, called a **watch**. After each watch the player **makes camp**:
an untimed pause to repair, build, buy and take one free pick. The run ends when
the tent falls. The score is the number of waves cleared.

## Player Fantasy

The dawn is not coming, and you knew that when you started. Every camp you make
is a bet on what the next watch will bring, and when the tent finally goes down
you can name the wave and what broke it.

## Detailed Rules

### The run

| Step | What happens | Ends when |
|---|---|---|
| Last Daylight | A normal day: gather, build, trade, give Rowan one order | 90 s pass, or the player holds N |
| Dusk | Same as today | Its timer ends |
| Watch | Five waves, with the usual 7 s between them | The fifth wave is fully dead |
| Make Camp | Spawns stop; the player prepares | The player holds N |
| Watch, Make Camp, ... | Repeats without limit | The tent reaches 0 HP |

**R1. Last Daylight happens once.** It uses the campaign's starting stock and
its day rules. Without it there is no way to pay for a first tower: the starting
stock is 6 wood and 3 stone, and an Arrow Tower costs 12 wood and 4 stone.

**R2. There is no dawn.** Nothing in the night refills the dog or the tent, and
nodes do not regrow. Critters killed after Last Daylight do not come back: today
they return after 22 s and drop meat worth 20 HP, which would be endless healing.

**R3. No rewind.** A tent loss ends the run. Dog KO stays an 8 s downtime.

### Make Camp

**R4. Camp follows every fifth wave.** It was every third until the user's first
playtest: a wave lasts about 20 s, so camp stopped the fight every minute and felt
like an interruption.

**R5. Camp is untimed and safe.** No spider is alive and none can spawn.
Because time is free here, nothing may heal over time: the daylight regeneration
(0.9 HP/s, plus the REGROW bonus) stays off all night. REGROW still improves
berries. Rowan's REST bonus (+10 HP) lasts until the first camp, then ends.

**R6. What the player can do.**

| Allowed | Not allowed |
|---|---|
| Place, upgrade, repair and salvage towers | Gather from trees, rocks, bushes or herbs |
| Patch the tent and buy camp upgrades | Give Rowan orders |
| Buy one Fang Mark; trade materials | Anything that waits on a timer |
| Eat berries | |
| Take one free pick | |

Berries keep both uses here: eat them to heal the dog, or spend them on a mark.

**R7. Salvage is paid once, on entering camp.** See F1. Drops still on the ground
are collected automatically at the same moment, before the game saves.

**R8. One free pick from three cards.** The price of a card is the two refused.

| Card | Gives | When it has nothing to give |
|---|---|---|
| MARK | One stack of a named Fang Mark, never a Widow mark, that is not on the shop's shelf | Card is left out |
| CAMP | One build slot, up to the existing maximum of 5 | Becomes "tent restored to full" |
| SUPPLIES | F1's salvage bundle a second time | Always available |

The gift waits at the campfire, with a marker over it. No menu opens by itself;
the player walks over and presses E. The tent stays the trading post.

The mark is chosen from the run seed and watch number, so reloading cannot
re-roll it. The pick is optional; leaving camp without it forfeits it, and the
N prompt says so.

**R9. Camp shows what is coming.** The banner line of the next watch's first
wave is shown during camp. It names a mood, never a count. This gives the player
something to build against.

**R10. Rowan is awake at camp.** He stands by the fire, because the human builds
the camp (main Pillar 3). He takes no orders after Last Daylight.

### Limits that used to come from nights and cycles

**R11. Slots** start at 2 and grow only through the CAMP card.
**R12. Camp upgrade tiers** start capped at 2. Each of the first two Widow kills
raises the cap by 1, to the existing maximum of 4.
**R13. The Widow's signature mark** is granted on the first Widow kill only.
**R14. The shop** sells at most one mark per camp, plus unlimited trades.

### Score and saving

**R15. Score is waves cleared.** The HUD shows the wave being fought; the record
and the end screen show waves cleared. A player who falls on wave 13 scored 12.
**R16. The record is written after every cleared wave**, so a crash cannot lose it.
**R17. A Long Night has its own save.** Neither mode can touch the other's run.
**R18. The run is saved only at camp**: on entry after salvage, and after each
purchase, pick or build. Loading returns to that camp and never pays salvage twice.
**R19. Quitting mid-watch returns to the last camp.** This can be used to retry a
watch. It is accepted because the record is local, and the alternative would
punish a closed browser tab.
**R20. When the tent falls, the endless save is deleted.** Last Daylight is not
saved, and neither is the first watch; closing the game before the first camp
loses the run.

## Formulas

### F1. Salvage at camp

`w = watch just finished (1-based)`, `s = min(w, salvage_cap)`

`k = waves_per_watch / 3`

`wood = round(k * (8 + 2s))`, `stone = round(k * (6 + s))`, `berries = round(k * 2)`, `herbs = round(k * 2)`

`k` pays for the extra waves, since the base values belong to a three-wave night.

| Variable | Range | Default | Source |
|---|---|---|---|
| `w` | 1 and up | n/a | run state |
| `salvage_cap` | 3 to 8 | 5 | `data/endless.json` |
| base and per-step values | n/a | as shown | existing `economy.clear` |

**Example:** watch 1 pays 17 wood, 12 stone, 3 berries and 3 herbs. Watch 5 and
later pay 30 wood, 18 stone, 3 berries and 3 herbs. Income stops growing at watch 5 while spider HP does not, which is part of
what ends a run. The campaign adds a day of gathering on top of this; endless
does not, so income is lower. How much lower has not been measured.

### F2. Waves cleared

`cleared = waves_per_watch * (watches finished) + waves cleared in this watch`

**Example:** two finished watches, then death on the second wave of the third:
`5 * 2 + 1 = 11`.

### F3. Camp tier cap

`cap = min(4, 2 + min(2, widow_kills))`

## Edge Cases

- **The last spider and the tent die on the same step:** the tent loss wins. The
  run ends and that wave is not counted.
- **Dog is KO when camp starts:** he gets up at once, with the HP a KO normally
  returns him with. He is not refilled.
- **A repair menu is open when a watch ends:** it closes.
- **All five slots and all marks owned:** cards are "tent restored" and SUPPLIES.
- **N held with a menu open or while placing:** ignored. Today only an open menu
  blocks it, so the placing check is new.
- **The endless save cannot be read:** the title says "SAVE UNREADABLE" and the
  file is kept. Only an explicit new run replaces it.
- **First-time player chooses The Long Night:** the existing four-step tutorial
  runs, since Last Daylight is a normal day.
- **Player builds nothing in Last Daylight:** allowed. They will probably lose in
  the first watch.

## Dependencies

| System | What this needs from it |
|---|---|
| 36 Endless Wave Generator | A composed wave for each index |
| 7 Save | A second run file and a `best_wave` value |
| 8 Phase Loop | A new `camp` phase |
| 12 Waves | Running five composed waves, then reporting the watch cleared |
| 13 Merchant, 10 Camp upgrades, 15 Marks | Unchanged menus, opened in camp |
| 23 HUD | Mode-specific labels |
| 34 Balance Harness | An endless sweep |

`systems-index.md` needs matching rows. Your main checkout already has
uncommitted edits to it, so this pass did not touch the file.

## Tuning Knobs

| Knob | Default | Safe range | Too low / too high |
|---|---|---|---|
| Last Daylight length | 90 s | 60 to 120 | Newcomers place no tower / the opening drags |
| Waves per watch | 5 | 3 to 6 | Camp interrupts / no time to plan |
| `salvage_cap` | 5 | 3 to 8 | Repairs unaffordable / camps never weaken |
| Slots at start | 2 | 2 to 3 | n/a / the CAMP card loses value |

Difficulty was tuned by the 2026-12-24 sweep (`production/qa/balance-long-night.md`).

## Acceptance Criteria

1. A new run gives one 90 s day and never enters a day or dawn again.
2. Camp starts after waves 5, 10 and 15, and at no other point.
3. Standing in camp for 5 minutes changes no HP or resource.
4. No node can be gathered in camp; towers can be placed and upgraded.
5. Entering camp, quitting and loading three times pays salvage once and shows
   the same three cards.
6. An endless run started, saved, lost and restarted leaves the campaign save
   file byte-identical, and the reverse.
7. Losing the tent on wave 7 records 6 and deletes the endless save.
8. The tent never gains HP unless the player pays, or takes the "restored" card.
9. The third Widow kill does not raise the tier cap above 4.
10. The existing campaign tests pass unchanged.
11. A critter killed after Last Daylight has not returned 60 s later.
12. Quitting during Last Daylight or the first watch leaves no endless save.
13. No MARK card ever offers a Widow mark.

## Open Questions

- Is a free pick plus one bought mark per camp too generous? The sweep and your
  playtest decide.
- Does an untimed camp drain the tension? If so, try a 45 s limit first.
