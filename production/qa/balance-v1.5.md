# Balance Report — v1.5 (Refinement)

Method: `tests/balance_sim.gd` drives the real `Game`, `WaveRunner`, `Enemies`,
`Towers`, camp menus, economy, merchant and berry heal headlessly. The baseline
runs two policies over the same seeded worlds, three cycles (15 nights), at
`dt = 0.05`. The v1.5 sweep keeps v1.4's **no-mark control**, **marks-enabled
party** and **per-mark ablation** structure and adds nothing to the harness
except the spawned-per-night column that story 002 introduced.

- **ACTIVE** — gathers, takes Rowan's orders, builds and upgrades through the
  real menus, places its seven pads on real buildable ground, buys at most one
  merchant mark per day, patches the camp, repairs at night, kites, bites,
  barks, dashes, eats berries.
- **PASSIVE** — stands still and builds nothing. Its survival is the floor the
  game must punish.
- **CONTROL / ABLATION** — the active policy with marks disabled, or with one
  mark held at its cap from the start. Only the mark differs.

Reproduce:

```bash
./run.sh --headless res://tests/balance_sim.tscn -- --seeds=25 --ablations=10
```

## Baseline acceptance (25 seeds)

| Criterion | Target | Measured | Result |
|---|---|---|---|
| Passive survival, nights 2–4 | under 40% | **0.0%** | PASS |
| Active survival, nights 2–4 | over 70% | **100.0%** | PASS |
| Cycle 2 night 1 active | comparable | 100.0% | PASS |
| Cycle 1 night 4 active | clearable | 100.0% | PASS |
| Cycle 1 night 5 (first Widow) | clearable | **100.0%** | PASS |
| Pads placed per run | > 0 (harness health) | **7.0** | PASS |

## Baseline results

| Night | Cycle | Active survival | Passive survival | Active tent HP | Towers | Stock | Drops | Patches | Marks bought | Spawned |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 100.0% | 0.0% | 130.0 | 2.0 | 27.4 | 0.8 | 0.0 | 0.0 | 15 |
| 2 | 1 | 100.0% | 0.0% | 129.6 | 2.0 | 34.7 | 2.4 | 0.1 | 1.0 | 23 |
| 3 | 1 | 100.0% | 0.0% | 163.1 | 3.0 | 40.4 | 2.9 | 0.3 | 2.0 | 34 |
| 4 | 1 | 100.0% | 0.0% | 162.5 | 3.0 | 67.1 | 4.2 | 2.4 | 3.0 | 43 |
| 5 | 1 | 100.0% | 0.0% | 159.1 | 4.0 | 49.8 | 11.7 | 3.0 | 4.0 | 53 |
| 6 | 2 | 100.0% | 0.0% | 176.4 | 3.0 | 28.2 | 1.4 | 0.1 | 5.0 | 16 |
| 7 | 2 | 100.0% | 0.0% | 176.4 | 4.0 | 36.8 | 1.8 | 0.7 | 6.0 | 25 |
| 8 | 2 | 100.0% | 0.0% | 176.4 | 5.0 | 45.4 | 3.8 | 0.8 | 7.0 | 38 |
| 9 | 2 | 100.0% | 0.0% | 181.4 | 5.0 | 39.1 | 5.0 | 1.5 | 8.0 | 46 |
| 10 | 2 | **56.0%** | 0.0% | 83.2 | 2.8 | 36.2 | 5.2 | 1.8 | 9.0 | 56 |
| 11 | 3 | 100.0% | 0.0% | 198.6 | 3.0 | 21.4 | 2.1 | 1.0 | 10.0 | 19 |
| 12 | 3 | 100.0% | 0.0% | 160.4 | 4.0 | 23.9 | 3.6 | 1.9 | 11.0 | 30 |
| 13 | 3 | 42.9% | 0.0% | 86.4 | 2.1 | 25.9 | 5.4 | 2.7 | 12.0 | 41 |
| 14 | 3 | 33.3% | 0.0% | 32.3 | 1.7 | 24.5 | 3.3 | 2.8 | 13.0 | 49 |
| 15 | 3 | 0.0% | 0.0% | — | — | 21.0 | 2.5 | 0.5 | 14.0 | 56 |

Pads are 7.0 on every night. "Drops" is loot *collected* during the night;
"patches" is tower repairs started; "spawned" is every body the wave runner
created that night. All are per-night averages.

## What moved against v1.4

| Night | v1.4 active survival | v1.5 active survival | Δ |
|---|---|---|---|
| 1–9 | 100.0% | 100.0% | ±0.0 |
| 10 (second Widow) | 64.0% | 56.0% | −8.0 |
| 11–12 | 100.0% | 100.0% | ±0.0 |
| 13 | 62.5% | **42.9%** | −19.6 |
| 14 | 30.0% | 33.3% | +3.3 |
| 15 | 0.0% | 0.0% | ±0.0 |

| Reading | v1.4 | v1.5 | Change |
|---|---|---|---|
| Survival nights, control arm (of 375) | 261 | **250** | −11 |
| Survival nights, marks-enabled arm (of 375) | 286 | **275** | −11 |
| Cycles observed | 1–3 | 1–3 | same |
| Widow 1 cleared | 100.0% | 100.0% | ±0.0 |
| Widow 2 cleared | 64.0% | 56.0% | −8.0 |

The wall did not move. Cycle 3 night 4 (night 14) is still where the active
arm dies most of the time, and the run still reaches cycle 3 in the same way.
What changed is how much a committed player loses on the way: eleven survival
nights across 375, about 3%.

Night 14 reading +3.3 is one seed of noise at 25 seeds (one run = 4 points); it
is reported, not interpreted. Night 13's −19.6 is five seeds and is the
throughput change landing where the camp is thinnest.

## Nights 3–5 throughput validation

Each night's wave schedule now spawns more bodies and splits its gates:

| Night | v1.4 total | v1.5 total | Change | Gates |
|---|---|---|---|---|
| 1 | 15 | 15 | ±0 | unchanged |
| 2 | 23 | 23 | ±0 | unchanged |
| 3 | 33 | **34** | +3% | 2 → 3 from wave 1 |
| 4 | 39 | **43** | +10% | 2–3 → 3 |
| 5 | 47 | **53** | +13% | 2–3 → 3, Widow unchanged |

Story 002 records its own discrepancy here: the story text claimed v1.4 totals
of 33 / 39 / 43, while this tree computed 32 / 39 / 47 before the change. The
new data was held to the **larger** reading on every night (`tests/unit/waves_test.gd`,
`V14_TOTALS`), so the increase above is measured against 33 / 39 / 47 and is the
conservative one.

Verdict on the change: **validated.** Nights 1–2 are untouched at 1.0 scale and
measure exactly as v1.4 did. Nights 3–5 have more bodies and three gates, and
the survival cost shows up first at the second Widow (−8 points) and at cycle 3
night 3 (−19.6 points) — the nights where the camp is at its thinnest — rather
than flattening the early game. A built camp still kills the Widow: 100% at the
first, 56% at the second, and every per-mark arm shifts Widow kill time by
−4.1% to +0.0%.

The Widow's own HP, summons and web were not touched, and the boss kill times
confirm it.

## Fang Mark sweep (25 seeds; ablations 10 seeds × 1 cycle)

| Arm | Seeds | Survival nights (of 375) | Worst night vs control |
|---|---|---|---|
| Control (no marks) | 25 | 250 | — |
| Marks enabled | 25 | 275 | night 14: +33.3 points |

Every per-mark ablation sits at +0.0 survival points on every night, and all 12
marks PASS the per-mark gate. The worst Widow kill-time shift is Cinder Fang at
−4.1%.

- **Per-mark gate (the registered bound — one mark against no marks): PASS.**
- **Party gate (the same band applied to the whole marks-enabled arm): FAIL.**
  Night 14 clears 33.3 points more often with marks than without.
- **Verdict: FAIL**, by the harness's existing all-or-nothing reducer.

This is the same misapplied bound v1.4 recorded, now one point wider. The
15-point bound is written per mark at cap on a cycle-1 staging; the party arm is
fourteen stacks bought one a day, which is what the acquisition system is for.
Unchanged recommendation and unchanged consequence: report the party number as a
reading, keep the per-mark gate as the one that answers a design question.

## The merchant price table, re-checked

The v1.4 close left this unvalidated. The v1.5 sweep gives the same answer, with
the purchase count now printed per night:

| Reading | v1.4 | v1.5 |
|---|---|---|
| Marks bought by night 15 | 14 | **14** |
| Purchase days available | 14 | 14 |
| Lowest stock at any night | 21.0 | 21.0 |
| Seeds that declined an affordable purchase | none observed | none observed |

**No price change.** The policy buys on every single day it is allowed to, at
the current 2–4 berries / 1–3 herbs, and finishes the run with 14 of the 18
stacks the nine purchasable marks can hold — four short only because the run
ended at night 15, not because a price was ever refused. (The three Widow
signatures are not sold at all; they are granted free on the cycle's first Widow
kill.) Prices are not what limits acquisition; the one-purchase-a-day rule is,
and it is unchanged.

Recording the evidence rather than editing a value is the story's rule: no
change without evidence that motivates it, and this sweep finds no seed that was
priced out.

## Playthrough observations (the changed nights)

A scripted observation pass, captured for the record:

- `01-night-3-lanes.png` — night 3, wave 1/3. The wave-start banner is the
  compact one (no band, title at glyph scale 1, two gold rules) and the wave
  pips read 1 of 3. Spawns appear across three columns rather than two, so a
  single kill zone no longer covers the field.
- `02-berry-split.png` — one berry at 50/95: the HUD reads 62/95 two seconds
  later, with a single `+10` popup and the berry count down by one. The second
  half is still draining, so the eat button shows `RX1`, not `RX2` — the 3 s
  cooldown is visible as a refusal window rather than a silent one.
- `03-quiet-intermission.png` — intermission at WAVE 2/3 with the board empty:
  no banner, no repair toast, no panel behind the text. The pips and the
  repair prompt carry the state.

**The human half is deferred.** Nobody played these nights by hand in this pass;
the captures above are state observations from scripted launches, not a
player's session. Berry pacing, whether three lanes feel fair rather than merely
harder, and whether the quiet HUD reads as calm or as unresponsive are questions
a still cannot answer. Flagged below.

## Decisions

| Lever | Value | Decision |
|---|---|---|
| `heal.berry_pool` | 20.0 | **Kept.** 10 now, 10 over 4 s; no seed starved. |
| `heal.berry_instant_share` | 0.5 | **Kept.** Matches the brief's "10 now and 10 more". |
| `heal.berry_overtime_seconds` | 4.0 | **Kept.** |
| `heal.berry_cooldown` | 3.0 | **Kept.** The refusal window is data-driven and visible. |
| `waves.night_1_2_scale` | 1.0 | **Kept at 1.0.** No playtest evidence to raise it; out of scope by the brief. |
| Night 3–5 wave data | `data/waves.json` | **Kept.** −11 survival nights of 375; the wall stays where it was. |
| Widow HP, summons, web | `data/difficulty.json` | **Kept.** Untouched; kill times confirm it. |
| Merchant mark prices | 2–4 berries, 1–3 herbs (`data/merchant.json`) | **Kept, unchanged.** No seed was priced out; the daily lock binds first. |
| Purchases per day | 1 | **Kept.** The acquisition limiter. |
| Offer count | 3 | **Kept.** |
| `hp_per_cycle` / `hp_per_night` | 1.60 / 1.16 | **Kept.** No change called for. |

## Open flags

1. **The party gate needs a decision, not a retune.** Carried from v1.4,
   unchanged in v1.5: +33.3 points at night 14 for a full roster. The 15-point
   band is meaningful per mark and meaningless for fourteen stacks. Either the
   harness drops the party arm's hard verdict, or the brief registers a party
   bound. Recommendation stands: report-only.
2. **The human playthrough is deferred.** The three changed nights were observed
   from scripted captures, not played. Whether three lanes feel fair, whether
   the berry's four-second tail is felt or merely noticed, and whether a silent
   intermission reads as calm are all playtest questions.
3. **Cycle 3 remains the wall, and now loses slightly earlier.** Nights 13–14
   read 42.9% / 33.3%. Numbers say it is hard; only a player says whether it is
   hard for the right reason. This is the same open flag v1.4 left, with the
   throughput change standing in front of it.
4. **Night 14's +3.3 is noise at 25 seeds.** One run is 4 points. Reported as
   measured, not as a signal.
5. **Paired RNG (carried from v1.3).** An ablation and its control diverge as
   soon as a mark effect spawns particles; the per-night party table is the
   mitigation.
6. **Salvage is unexercised.** The policy never salvages, so the slot-return
   path is tested by unit and manual plan but not measured here.

## Limitations

- One scripted policy; input and target selection are not human.
- Ablations run one cycle, so a mark that only matters in cycle 3 would not show.
- The harness measures survival, not whether a mark, a price or a merchant visit
  is *fun*; playtests still decide that.
