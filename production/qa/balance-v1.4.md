# Balance Report — v1.4 (Merchant and Free Slots)

Method: `tests/balance_sim.gd` drives the real `Game`, `WaveRunner`, `Enemies`,
`Towers`, camp menus, economy and the merchant headlessly. The baseline runs two
policies over the same seeded worlds, three cycles (15 nights), at `dt = 0.05`.
The v1.4 sweep keeps v1.3's **no-mark control**, **marks-enabled** party and
**per-mark ablation** structure, and adds the new economy readings.

- **ACTIVE** — gathers, takes Rowan's orders, builds and upgrades through the
  real menus, places its seven pads on real buildable ground, buys at most one
  merchant mark per day, patches the camp, repairs at night, kites, bites,
  barks, dashes, eats berries.
- **PASSIVE** — stands still and builds nothing. Its survival is the floor the
  game must punish.
- **CONTROL / ABLATION** — the active policy with marks disabled, or with one
  mark held at its cap from the start. Only the mark differs.

Two harness changes in v1.4, both load-bearing:

1. **Pads resolve against `world.build_spots`.** The legacy pad anchors are
   snapped to the nearest real buildable-ground point within 40 px; the east
   anchor sits 13.9 px from its lane, under the 14 px floor, and had no spot at
   its exact coordinates. An anchor with no reachable spot now fails the run
   loudly instead of measuring a game no player can play.
2. **Zero-pad runs are a harness bug, not a balance result.** `_pad_line` prints
   `HARNESS BUG` rather than a pass if the policy placed no pads, and the suite
   checks both readings.
3. **The merchant cap is asserted in the harness self-check.** One stack a day
   for the active policy, none for the passive policy, none with
   `marks_enabled = false`.

Reproduce:

```bash
./run.sh --headless res://tests/balance_sim.tscn -- --seeds=25 --ablations=10
```

## Baseline acceptance (25 seeds)

| Criterion | Target | Measured | Result |
|---|---|---|---|
| Passive survival, nights 2–4 | under 40% | **0.0%** | PASS |
| Active survival, nights 2–4 | over 70% | **100.0%** | PASS |
| Cycle 2 night 1 vs cycle 1 night 4.5 | comparable | both 100% | PASS |
| Cycle 1 night 5 (first Widow) | clearable | **100.0%** | PASS |
| Passive can clear night 1 | must not | 0.0% | PASS |
| Pads placed per run | > 0 (harness health) | **7.0** | PASS |

## Baseline results

| Night | Cycle | Active survival | Passive survival | Active tent HP | Towers | Stock | Drops | Patches | Stacks bought |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 100.0% | 0.0% | 130.0 | 2.0 | 27.4 | 0.8 | 0.0 | 0.0 |
| 2 | 1 | 100.0% | 0.0% | 129.6 | 2.0 | 34.7 | 2.4 | 0.1 | 1.0 |
| 3 | 1 | 100.0% | 0.0% | 150.8 | 3.0 | 39.5 | 2.5 | 0.4 | 2.0 |
| 4 | 1 | 100.0% | 0.0% | 150.3 | 3.0 | 66.2 | 4.8 | 2.4 | 3.0 |
| 5 | 1 | 100.0% | 0.0% | 148.6 | 4.0 | 45.0 | 9.4 | 2.6 | 4.0 |
| 1 | 2 | 100.0% | 0.0% | 181.2 | 3.0 | 28.3 | 1.2 | 0.0 | 5.0 |
| 2 | 2 | 100.0% | 0.0% | 181.2 | 4.0 | 37.2 | 2.0 | 0.6 | 6.0 |
| 3 | 2 | 100.0% | 0.0% | 181.8 | 5.0 | 45.8 | 4.3 | 0.4 | 7.0 |
| 4 | 2 | 100.0% | 0.0% | 176.0 | 5.0 | 38.8 | 4.6 | 1.8 | 8.0 |
| 5 | 2 | **64.0%** | 0.0% | 78.3 | 3.2 | 40.2 | 3.5 | 2.5 | 9.0 |
| 1 | 3 | 100.0% | 0.0% | 192.1 | 3.0 | 21.0 | 2.1 | 1.0 | 10.0 |
| 2 | 3 | 100.0% | 0.0% | 149.7 | 4.0 | 24.3 | 3.4 | 1.8 | 11.0 |
| 3 | 3 | 62.5% | 0.0% | 80.2 | 3.1 | 28.6 | 4.3 | 2.8 | 12.0 |
| 4 | 3 | 30.0% | 0.0% | 67.6 | 1.5 | 24.1 | 5.1 | 2.6 | 13.0 |
| 5 | 3 | 0.0% | 0.0% | — | — | 21.0 | 3.7 | 2.3 | 14.0 |

Pads are 7.0 on every night (the policy places all seven before night 1 and
salvaging is not exercised). "Drops" is loot *collected* during the night;
"patches" is tower repairs started. Both are per-night averages.

## What moved against v1.3

| Reading | v1.3 | v1.4 | Change |
|---|---|---|---|
| Cycle 1 night 5 (first Widow) | 96.0% | 100.0% | +4.0 |
| Cycle 2 night 5 (second Widow) | 0.0% | **64.0%** | +64.0 |
| Cycle 3 observable | no | yes (nights 11–15) | new |
| Survival nights, control arm (of 375) | 229 | 261 | +32 |

The v1.3 report called the cycle-2 Widow "the wall" and could not observe cycle
3 at all. v1.4 clears it 64% of the time and reaches cycle 3, where night 3 of
the cycle (night 13) falls to 62.5%, night 4 to 30% and night 5 to 0%. **The
wall did not go away; it moved one cycle later.**

Enemy data did not change, so the shift comes from the player side. Two v1.4
changes plausibly explain it, and this sweep does **not** isolate which:

- **Repair has a supply.** The policy patches 2.5 towers a night at the second
  Widow, fed by wood that now drops in combat. v1.3 recorded no repair count, so
  the change in repair *volume* is unmeasured — but wood had no night-time source
  then, so a mid-wave patch could only come from the day's gathering.
- **Placement is free and chosen.** Seven pads can sit anywhere on buildable
  ground, so the policy can cluster towers near the lanes instead of accepting
  the fixed anchors.

The mark economy pushes the other way — a draft mark was free, a merchant mark
costs berries and herbs — so the net +64 points is not simply "more upgrades".
Isolating it would need an ablation of the repair policy against the placement
model; that is a harness change, not a data one, and is listed as an open flag.

## Fang Mark sweep (25 seeds; ablations 10 seeds × 1 cycle)

### Party

| Arm | Seeds | Survival nights (of 375) | Worst night vs control |
|---|---|---|---|
| Control (no marks) | 25 | 261 | — |
| Marks enabled | 25 | 286 | night 14: +30.0 points |

| Night | Control survival | Marks survival | Delta |
|---|---|---|---|
| 1 | 100.0% | 100.0% | +0.0 |
| 2 | 100.0% | 100.0% | +0.0 |
| 3 | 96.0% | 100.0% | +4.0 |
| 4 | 100.0% | 100.0% | +0.0 |
| 5 | 95.8% | 100.0% | +4.2 |
| 6 | 100.0% | 100.0% | +0.0 |
| 7 | 100.0% | 100.0% | +0.0 |
| 8 | 100.0% | 100.0% | +0.0 |
| 9 | 100.0% | 100.0% | +0.0 |
| 10 | 60.9% | 64.0% | +3.1 |
| 11 | 100.0% | 100.0% | +0.0 |
| 12 | 100.0% | 100.0% | +0.0 |
| 13 | 42.9% | 62.5% | +19.6 |
| 14 | 0.0% | 30.0% | +30.0 |

### Per mark

| Mark | Family | Survived (of 50) | Worst night | Δ survival | Widow kill time | Verdict |
|---|---|---|---|---|---|---|
| Cinder Fang | bite | 50 | 1 | +0.0 | −2.7% | PASS |
| Echo Step | dash | 50 | 1 | +0.0 | +0.3% | PASS |
| Guard | survival | 50 | 1 | +0.0 | +0.0% | PASS |
| Red Tooth | bite | 47 | 1 | +0.0 | +3.7% | PASS |
| Regrow | survival | 50 | 1 | +0.0 | +0.0% | PASS |
| Scavenge | survival | 50 | 1 | +0.0 | +2.4% | PASS |
| Silk-Sever | dash | 50 | 1 | +0.0 | +0.0% | PASS |
| Thorncoat | dash | 47 | 1 | +0.0 | +1.4% | PASS |
| Wide Fang | bite | 47 | 1 | +0.0 | +3.8% | PASS |
| Widow's Brood | widow | 50 | 1 | +0.0 | +4.6% | PASS |
| Widow's Kiss | widow | 47 | 1 | +0.0 | +1.5% | PASS |
| Widow's Veil | widow | 47 | 1 | +0.0 | +0.1% | PASS |

### The gates

Thresholds: no mark may add more than **15 points** of survival on any night,
and none may shift the Widow kill time by more than **25%**.

- **Per-mark gate (the registered bound — one mark against no marks): PASS.**
  All 12 ablations sit at +0.0 points; the worst Widow shift is Widow's Brood at
  +4.6%.
- **Party gate (the same band applied to the whole marks-enabled arm): FAIL.**
  The party clears night 13 19.6 points and night 14 30.0 points more often than
  the control.
- **Verdict: FAIL**, by the harness's existing all-or-nothing reducer.

The party gate is a **misapplied bound, not a tuning defect.** The registered
15-point bound is written for "does *this mark* trivialise a night", and it is
measured with one mark held at its cap on a cycle-1 staging. The party arm is a
different thing: by night 14 it has bought **fourteen stacks**, one per day, out
of the eighteen the purchasable roster can hold — because that is exactly what
the acquisition system is for. Fourteen stacks being 30 points better than none
at the hardest night of the run is the intended power curve, and 30% survival at
that night is still a loss seven times in ten.

The number is left visible rather than tuned away: a later retune that pushed
the party back inside the per-mark band would have to make the marks nearly
worthless. What it does say is that **cycle 3 is now the difficulty wall** and
that marks carry more of the run once the roster is full — which is a design
question for a playtest, not a data edit.

## The economy

Nightly per-run averages (active policy, 25 seeds):

| Night | Drops collected | Patches started | Stacks bought |
|---|---|---|---|
| 1 | 0.8 | 0.0 | 0 |
| 2 | 2.4 | 0.1 | 1 |
| 3 | 2.5 | 0.4 | 2 |
| 4 | 4.8 | 2.4 | 3 |
| 5 | 9.4 | 2.6 | 4 |
| 10 (2nd Widow) | 3.5 | 2.5 | 9 |
| 13 | 4.3 | 2.8 | 12 |
| 14 | 5.1 | 2.6 | 13 |

- **Repair now has a supply.** Before v1.4 the drop table had no wood at all,
  so a broken tower could not be rebuilt from the night's dead. With wood at
  12% per normal enemy the policy repairs 0–2.8 towers a night, rising with the
  wave size as it should.
- **The daily purchase lock, not the price, is what limits marks.** The policy
  buys every single day it can — 14 stacks by night 14, of 18 available — at
  2–4 berries / 1–3 herbs. Prices are not binding for an engaged player; the
  one-per-day rule is.
  That is the intended shape (upgrading is a decision with a rhythm), but it
  means **price changes alone will not slow acquisition down**; only the cap
  will.
- **Drops die at dawn**, so there is no hoarding ceiling to tune — the effective
  repair budget is one or two patches a night, which is what the table shows.

## Decisions

| Lever | Value | Decision |
|---|---|---|
| Wood drop chance (normal enemies) | 0.12 | **Kept.** Repairs run 0–2.8 a night; no run starved or overflowed. |
| Carapace stone drop | 0.5 | **Kept.** Unchanged from v1.3. |
| Widow bounty | `{stone: 6, wood: 6, herbs: 2}` | **Kept.** Replaces the old hardcoded pickups 1:1 in value. |
| Merchant mark prices | 2–4 berries, 1–3 herbs (`data/merchant.json`) | **Kept for v1.4; flagged.** The daily lock binds first, so a price pass would not change what the sweep measures. |
| Purchases per day | 1 | **Kept.** The acquisition limiter. |
| Offer count | 3 | **Kept.** |
| `hp_per_cycle` | 1.60 | **Kept.** Cycle 2 now clears; cycle 3 is the wall. |
| `hp_per_night` | 1.16 | **Kept.** Cycle 1 is 100% for an engaged player, 0% for a passive one. |
| All Fang Mark params | `data/fang_marks.json` | **Kept.** Every ablation is inside both thresholds. |

## Open flags

1. **The party gate needs a decision, not a retune.** The 15-point band is
   meaningful per mark and meaningless for a full roster. Either the harness
   should drop the party arm's hard verdict (report it as a reading), or the
   brief should register a *party* bound (e.g. "a full roster may not clear a
   night the control loses outright"). Recommendation: report-only; the per-mark
   gate is the one that answers a design question.
2. **Cycle 3 needs a playtest.** The harness reaches it for the first time and
   loses night 3, 4 and 5 at 62.5% / 30% / 0%. Numbers say it is hard; only a
   player says whether it is hard for the right reason.
3. **Prices are not exercised.** With one purchase a day and a stock that never
   runs dry, no seed ever declined a purchase it wanted. A price knob cannot be
   validated by this policy, only by a player who is choosing between a mark and
   a tower.
4. **Paired RNG (carried from v1.3).** An ablation and its control diverge as
   soon as a mark effect spawns particles. The per-night party table is the
   mitigation: it shows the divergence by night rather than only in the total.
5. **Salvage is unexercised.** The policy never salvages, so the slot-return
   path is tested (unit + manual plan) but not measured.

## Limitations

- One scripted policy; input and target selection are not human.
- Ablations run one cycle, so a mark that only matters in cycle 3 would not show.
- The harness measures survival, not whether a mark, a price or a merchant visit
  is *fun*; playtests still decide that.
