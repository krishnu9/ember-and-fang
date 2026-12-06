# Balance Report — v1.7 (Cycle Persistence Retune)

Date: 2026-12-06
Commit under test: `adf42ed` plus the in-progress v1.7 working tree
Milestone: v1.7
Status: **BLOCKED — no approved tuning candidate passes the v1.5 curve.**

## Summary

Occupied towers now persist across a cycle, and the v1.5 mechanics-only run
shows how much that changes the late curve. The approved deterministic search
covered:

- every `hp_per_cycle` point from 1.60 to 1.95 in 0.05 steps;
- every approved damage tier (1.15, 1.17, 1.19, 1.21) on that HP grid;
- one changed `cycle_add` group at a time (spitter, splitter, armored; 0/1/2);
- a full splitter `cycle_add = 2` HP × damage grid.

That approved search contains 73 complete candidates. A further 32 two-group
combinations were run as exploratory evidence after the approved search failed;
they were outside the approved tuning scope and are not eligible for selection.

No candidate places **cycle 3 night 3 (global night 13)** inside 36–48% while
keeping cycle 3 night 4 (global night 14) inside 24–44% at 25 seeds × 3
cycles. Night 13 is the hard bracket: every sampled candidate is either
**≥ 66.7%** or **≤ 33.3%**. The closest sampled pass-throughs skip the band
entirely. Per the approved rule, no lever outside the grid was invented and no
non-passing value was applied. `data/difficulty.json` and `data/waves.json`
remain at the mechanics baseline.

## Method

`tests/balance_sim.gd` drives the real `Game`, `WaveRunner`, `Enemies`,
`Towers`, camp menus, economy, merchant and berry heal headlessly at
`dt = 0.05`. Search runs used the approved lower-cost form:

```bash
./run.sh --headless res://tests/balance_sim.tscn -- --seeds=25 --ablations=1
```

The final run used the required full form:

```bash
./run.sh --headless res://tests/balance_sim.tscn -- --seeds=25 --ablations=10
```

The ACTIVE policy gathers, takes Rowan's orders, builds and upgrades through
the real APIs, buys at most one merchant mark per day, patches the camp,
repairs at night, kites, bites, barks, dashes and eats berries. PASSIVE stands
still and builds nothing. CONTROL disables marks; each per-mark ablation holds
one mark at cap from the start.

All candidate logs are retained under `/tmp/emberfang-cand-*.txt`; the final
run is `/tmp/emberfang-balance-v1.7-final.txt`.

## Pre-change v1.5 baseline

`/tmp/emberfang-balance-before.txt`, 25 seeds × 3 cycles, before cycle
persistence. Pads were 7.0 per active night and towers were salvaged at the
rollover.

| Night | Cycle | Active | Passive | Active HP | Towers | Stock | Drops | Patches | Pads | Marks | Spawned |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1 | 100.0% | 0.0% | 130.0 | 2.0 | 27.4 | 0.8 | 0.0 | 7.0 | 0.0 | 15 |
| 2 | 1 | 100.0% | 0.0% | 129.6 | 2.0 | 34.7 | 2.4 | 0.1 | 7.0 | 1.0 | 23 |
| 3 | 1 | 100.0% | 0.0% | 163.1 | 3.0 | 40.4 | 2.9 | 0.3 | 7.0 | 2.0 | 34 |
| 4 | 1 | 100.0% | 0.0% | 162.5 | 3.0 | 67.1 | 4.2 | 2.4 | 7.0 | 3.0 | 43 |
| 5 | 1 | 100.0% | 0.0% | 159.1 | 4.0 | 49.8 | 11.7 | 3.0 | 7.0 | 4.0 | 53 |
| 6 | 2 | 100.0% | 0.0% | 176.4 | 3.0 | 28.2 | 1.4 | 0.1 | 7.0 | 5.0 | 16 |
| 7 | 2 | 100.0% | 0.0% | 176.4 | 4.0 | 36.8 | 1.8 | 0.7 | 7.0 | 6.0 | 25 |
| 8 | 2 | 100.0% | 0.0% | 176.4 | 5.0 | 45.4 | 3.8 | 0.8 | 7.0 | 7.0 | 38 |
| 9 | 2 | 100.0% | 0.0% | 181.4 | 5.0 | 39.1 | 5.0 | 1.5 | 7.0 | 8.0 | 46 |
| 10 | 2 | **56.0%** | 0.0% | 83.2 | 2.8 | 36.2 | 5.2 | 1.8 | 7.0 | 9.0 | 56 |
| 11 | 3 | 100.0% | 0.0% | 198.6 | 3.0 | 21.4 | 2.1 | 1.0 | 7.0 | 10.0 | 19 |
| 12 | 3 | 100.0% | 0.0% | 160.4 | 4.0 | 23.9 | 3.6 | 1.9 | 7.0 | 11.0 | 30 |
| 13 | 3 | **42.9%** | 0.0% | 86.4 | 2.1 | 25.9 | 5.4 | 2.7 | 7.0 | 12.0 | 41 |
| 14 | 3 | **33.3%** | 0.0% | 32.3 | 1.7 | 24.5 | 3.3 | 2.8 | 7.0 | 13.0 | 49 |
| 15 | 3 | **0.0%** | 0.0% | — | — | 21.0 | 2.5 | 0.5 | 7.0 | 14.0 | 56 |

The pre-change run passes the curve bands by construction. Its nights 6–15
read 100.0 / 100.0 / 100.0 / 100.0 / 56.0 / 100.0 / 100.0 / 42.9 / 33.3 / 0.0,
passive night 1 = 0.0%, passive nights 2–4 = 0.0%, and every early night =
100.0%.
It is historical evidence from the old rollover, not a candidate under the new
mechanics.

## Mechanics-only baseline (persistence, no retune)

`/tmp/emberfang-balance-mechanics.txt`, 25 seeds × 3 cycles, with occupied
towers carried across cycles and `hp_per_cycle 1.60`, `dmg_per_cycle 1.15`.

| Night | Cycle | Active | Passive | Active HP | Towers | Stock | Drops | Patches | Pads | Marks | Spawned |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1 | 100.0% | 0.0% | 130.0 | 2.0 | 27.4 | 0.8 | 0.0 | 2.0 | 0.0 | 15 |
| 2 | 1 | 100.0% | 0.0% | 129.6 | 2.0 | 34.7 | 2.4 | 0.1 | 2.0 | 1.0 | 23 |
| 3 | 1 | 100.0% | 0.0% | 163.1 | 3.0 | 40.4 | 2.9 | 0.3 | 3.0 | 2.0 | 34 |
| 4 | 1 | 100.0% | 0.0% | 162.5 | 3.0 | 66.9 | 4.2 | 2.4 | 3.0 | 3.0 | 43 |
| 5 | 1 | 100.0% | 0.0% | 164.9 | 4.0 | 49.6 | 12.2 | 3.1 | 4.0 | 4.0 | 53 |
| 6 | 2 | 100.0% | 0.0% | 197.2 | 4.0 | 42.2 | 0.8 | 0.3 | 4.0 | 5.0 | 16 |
| 7 | 2 | 100.0% | 0.0% | 211.6 | 4.0 | 39.5 | 1.2 | 0.3 | 4.0 | 6.0 | 25 |
| 8 | 2 | 100.0% | 0.0% | 216.4 | 5.0 | 50.8 | 3.4 | 1.1 | 5.0 | 7.0 | 38 |
| 9 | 2 | 100.0% | 0.0% | 217.5 | 5.0 | 56.7 | 2.9 | 2.6 | 5.0 | 8.0 | 46 |
| 10 | 2 | **68.0%** | 0.0% | 137.0 | 4.7 | 40.6 | 8.2 | 4.1 | 4.7 | 9.0 | 56 |
| 11 | 3 | 100.0% | 0.0% | 221.8 | 5.0 | 28.4 | 1.0 | 0.1 | 5.0 | 10.0 | 19 |
| 12 | 3 | 100.0% | 0.0% | 209.8 | 5.0 | 51.8 | 2.2 | 1.0 | 5.0 | 11.0 | 30 |
| 13 | 3 | **100.0%** | 0.0% | 234.8 | 5.0 | 40.6 | 4.8 | 2.2 | 5.0 | 12.0 | 41 |
| 14 | 3 | **100.0%** | 0.0% | 236.2 | 5.0 | 41.3 | 6.4 | 2.2 | 5.0 | 13.0 | 49 |
| 15 | 3 | **11.8%** | 0.0% | 82.0 | 5.0 | 23.4 | 4.3 | 2.0 | 5.0 | 14.0 | 59 |

The persistence mechanics make the camp stronger than the v1.5 baseline on
nights 6–14: the third-cycle wall moves from night 13/14 to night 15. The
mechanics baseline fails four curve rows (night 10, 13, 14 and 15).

## Target bands and final acceptance

Target: nights 1–9 and 11–12 **each ≥ 90%**; night 10 **48–64%**; night 13
**36–48%**; night 14 **24–44%**; night 15 **0–8%**; passive night 1 **0%**;
passive nights 2–4 **< 40%**; all 12 per-mark rows pass; the party arm is
report-only.

Final run: 25 seeds × 3 cycles, 10 ablation seeds.

| Criterion | Target | Final | Result |
|---|---|---|---|
| Passive night 1 | 0% | 0.0% | PASS |
| Passive nights 2–4 | < 40% | 0.0% | PASS |
| Active minimum, nights 1–9 and 11–12 | ≥ 90% | 100.0% | PASS |
| Active night 10 | 48–64% | 68.0% | **FAIL** |
| Active night 13 | 36–48% | 100.0% | **FAIL** |
| Active night 14 | 24–44% | 100.0% | **FAIL** |
| Active night 15 | 0–8% | 11.8% | **FAIL** |
| Per-mark gate (12 rows) | all pass | all pass | PASS |
| Party arm (report-only) | no gate | night 14 +13.3 points | reported |
| Cycle rollover towers | all kept | 44/44 | PASS |
| Pads standing per active night | harness health | 4.0 | PASS |

**Final verdict: FAIL on the curve.** The unchanged mechanics baseline cannot
be the v1.7 final tuning.

## Tuning ledger

The search followed the approved order: HP grid, then HP × damage, then one
`cycle_add` group, then up to two groups. Every row below is a complete
25-seed × 3-cycle candidate. `n10`, `n13`, `n14`, `n15` are active survival
percentages; `early` is the minimum over nights 1–9 and 11–12. All values are
against the unchanged `night_1_2_scale = 1.0` and the current wave table.

### Stage A — HP-only grid, `dmg_per_cycle 1.15`

| HP | n10 | n13 | n14 | n15 | Result |
|---:|---:|---:|---:|---:|---|
| 1.60 | 68.0 | 100.0 | 100.0 | 11.8 | FAIL n13/n15 |
| 1.65 | 72.0 | 100.0 | 100.0 | 5.6 | FAIL n13 |
| 1.70 | 76.0 | 94.7 | 94.4 | 11.8 | FAIL n10/n13/n14/n15 |
| 1.75 | 64.0 | 100.0 | 68.8 | 0.0 | FAIL n13/n14 |
| 1.80 | 70.8 | 100.0 | 70.6 | 0.0 | FAIL n10/n13/n14 |
| 1.85 | 84.0 | 100.0 | 52.4 | 9.1 | FAIL n10/n13/n14/n15 |
| 1.90 | 60.0 | 93.3 | 50.0 | 0.0 | FAIL n13/n14 |
| 1.95 | 56.0 | 92.9 | 30.8 | 0.0 | FAIL n13 |

### Stage B — HP × damage grid

All 24 rows fail night 13. The best night-13 reading in this stage is 86.7%.

| HP | DMG | n10 | n13 | n14 | n15 | Result |
|---:|---:|---:|---:|---:|---:|---|
| 1.60 | 1.17 | 76.0 | 100.0 | 94.7 | 5.6 | FAIL n13/n14 |
| 1.65 | 1.17 | 76.0 | 100.0 | 89.5 | 0.0 | FAIL n13/n14 |
| 1.70 | 1.17 | 88.0 | 95.5 | 100.0 | 4.8 | FAIL n10/n13/n14 |
| 1.75 | 1.17 | 64.0 | 100.0 | 81.2 | 7.7 | FAIL n13/n14 |
| 1.80 | 1.17 | 68.0 | 100.0 | 82.4 | 0.0 | FAIL n10/n13/n14 |
| 1.85 | 1.17 | 76.0 | 94.7 | 44.4 | 0.0 | FAIL n10/n13 |
| 1.90 | 1.17 | 56.0 | 100.0 | 35.7 | 0.0 | FAIL n13 |
| 1.95 | 1.17 | 60.0 | 93.3 | 35.7 | 0.0 | FAIL n13 |
| 1.60 | 1.19 | 80.0 | 100.0 | 95.0 | 10.5 | FAIL n10/n13/n14/n15 |
| 1.65 | 1.19 | 72.0 | 100.0 | 83.3 | 20.0 | FAIL n10/n13/n14/n15 |
| 1.70 | 1.19 | 72.0 | 100.0 | 83.3 | 13.3 | FAIL n10/n13/n14/n15 |
| 1.75 | 1.19 | 68.0 | 100.0 | 76.5 | 7.7 | FAIL n10/n13/n14 |
| 1.80 | 1.19 | 60.0 | 93.3 | 64.3 | 0.0 | FAIL n13/n14 |
| 1.85 | 1.19 | 68.0 | 94.1 | 50.0 | 0.0 | FAIL n10/n13/n14 |
| 1.90 | 1.19 | 60.0 | 100.0 | 33.3 | 0.0 | FAIL n13 |
| 1.95 | 1.19 | 56.0 | 92.9 | 30.8 | 0.0 | FAIL n13 |
| 1.60 | 1.21 | 72.0 | 100.0 | 94.4 | 5.9 | FAIL n10/n13/n14 |
| 1.65 | 1.21 | 68.0 | 100.0 | 76.5 | 15.4 | FAIL n10/n13/n14/n15 |
| 1.70 | 1.21 | 60.0 | 100.0 | 80.0 | 0.0 | FAIL n13/n14 |
| 1.75 | 1.21 | 64.0 | 100.0 | 50.0 | 12.5 | FAIL n13/n14/n15 |
| 1.80 | 1.21 | 56.0 | 100.0 | 28.6 | 0.0 | FAIL n13 |
| 1.85 | 1.21 | 64.0 | 100.0 | 50.0 | 0.0 | FAIL n13/n14 |
| 1.90 | 1.21 | 60.0 | 86.7 | 38.5 | 0.0 | FAIL n13 |
| 1.95 | 1.21 | 60.0 | 86.7 | 46.2 | 0.0 | FAIL n13/n14 |

### Stage C — one `cycle_add` group at 1.90/1.21 and 1.80/1.21

Values are the group's `cycle_add`; the other two groups stay at 1.0. All
armored/spitter rows fail night 13. Splitter 2 is the only lever that moves
night 13 materially, and at 1.90/1.21 it overshoots downward.

| HP/DMG | Group | Value | n10 | n13 | n14 | n15 | Result |
|---|---|---:|---:|---:|---:|---:|---|
| 1.90/1.21 | armored | 2 | 48.0 | 75.0 | 0.0 | 0.0 | FAIL n13/n14 |
| 1.90/1.21 | spitter | 2 | 40.0 | 80.0 | 0.0 | 0.0 | FAIL n10/n13/n14 |
| 1.90/1.21 | splitter | 2 | 16.0 | **25.0** | 0.0 | 0.0 | FAIL n10/n13/n14 |
| 1.90/1.21 | armored | 0 | 76.0 | 100.0 | 68.4 | 7.7 | FAIL n10/n13/n14 |
| 1.90/1.21 | spitter | 0 | 100.0 | 100.0 | 96.0 | 0.0 | FAIL n10/n13/n14 |
| 1.90/1.21 | splitter | 0 | 72.0 | 100.0 | 94.4 | 11.8 | FAIL n10/n13/n14/n15 |
| 1.80/1.21 | armored | 2 | 84.0 | 85.0 | 35.3 | 0.0 | FAIL n10/n13 |
| 1.80/1.21 | spitter | 2 | 56.0 | 92.9 | 61.5 | 12.5 | FAIL n13/n14/n15 |
| 1.80/1.21 | splitter | 2 | 54.2 | 84.6 | 18.2 | 50.0 | FAIL n13/n14/n15 |

### Stage D — splitter `cycle_add 2` across the HP × damage grid

The splitter lever alone. Night 13 is never inside 36–48%; the observed values
bracket the band at **33.3%** (1.95/1.19) and **66.7%** (1.95/1.15) / **69.2%**
(1.80/1.15). Values marked `early` also miss the ≥ 90% early band.

| HP | DMG | early | n10 | n13 | n14 | n15 | Result |
|---:|---:|---:|---:|---:|---:|---:|---|
| 1.60 | 1.15 | 100.0 | 48.0 | 100.0 | 75.0 | 0.0 | FAIL n13/n14 |
| 1.60 | 1.17 | 100.0 | 56.0 | 100.0 | 85.7 | 16.7 | FAIL n13/n14/n15 |
| 1.60 | 1.19 | 100.0 | 52.0 | 100.0 | 69.2 | 11.1 | FAIL n13/n14/n15 |
| 1.60 | 1.21 | 100.0 | 56.0 | 92.9 | 76.9 | 0.0 | FAIL n13/n14 |
| 1.65 | 1.15 | 100.0 | 64.0 | 100.0 | 87.5 | 0.0 | FAIL n13/n14 |
| 1.65 | 1.17 | 100.0 | 64.0 | 100.0 | 75.0 | 16.7 | FAIL n13/n14/n15 |
| 1.65 | 1.19 | 100.0 | 36.0 | 100.0 | 100.0 | 11.1 | FAIL n10/n13/n14/n15 |
| 1.65 | 1.21 | 100.0 | 24.0 | 100.0 | 83.3 | 0.0 | FAIL n10/n13/n14 |
| 1.70 | 1.15 | 100.0 | 44.0 | 100.0 | 36.4 | 0.0 | FAIL n10/n13 |
| 1.70 | 1.17 | 100.0 | 32.0 | 100.0 | 75.0 | 0.0 | FAIL n10/n13/n14 |
| 1.70 | 1.19 | 100.0 | 48.0 | 100.0 | 66.7 | 0.0 | FAIL n13/n14 |
| 1.70 | 1.21 | 100.0 | 52.0 | 92.3 | 66.7 | 0.0 | FAIL n13/n14 |
| 1.75 | 1.15 | 100.0 | 52.0 | 84.6 | 27.3 | 0.0 | FAIL n13 |
| 1.75 | 1.17 | 100.0 | 60.0 | 100.0 | 33.3 | 0.0 | FAIL n13 |
| 1.75 | 1.19 | 100.0 | 60.0 | 86.7 | 69.2 | 11.1 | FAIL n13/n14/n15 |
| 1.75 | 1.21 | 100.0 | 56.0 | 100.0 | 50.0 | 0.0 | FAIL n13/n14 |
| 1.80 | 1.15 | 100.0 | 52.0 | 69.2 | 11.1 | 0.0 | FAIL n13/n14 |
| 1.80 | 1.17 | 96.0 | 45.8 | 72.7 | 25.0 | 0.0 | FAIL n10/n13 |
| 1.80 | 1.19 | 96.0 | 45.8 | 81.8 | 11.1 | 0.0 | FAIL n10/n13/n14 |
| 1.80 | 1.21 | 96.0 | 54.2 | 84.6 | 18.2 | 50.0 | FAIL n13/n14/n15 |
| 1.85 | 1.15 | 100.0 | 60.0 | 86.7 | 15.4 | 0.0 | FAIL n13/n14 |
| 1.85 | 1.17 | 100.0 | 56.0 | 100.0 | 14.3 | 0.0 | FAIL n13/n14 |
| 1.85 | 1.19 | 100.0 | 60.0 | 93.3 | 7.1 | 0.0 | FAIL n13/n14 |
| 1.85 | 1.21 | 92.9 | 56.0 | 76.9 | 0.0 | 0.0 | FAIL n13/n14 |
| 1.90 | 1.15 | 100.0 | 32.0 | 87.5 | 0.0 | 0.0 | FAIL n10/n13/n14 |
| 1.90 | 1.17 | 100.0 | 24.0 | 100.0 | 16.7 | 0.0 | FAIL n10/n13/n14 |
| 1.90 | 1.19 | 100.0 | 8.0 | 100.0 | 0.0 | 0.0 | FAIL n10/n13/n14 |
| 1.90 | 1.21 | 100.0 | 16.0 | **25.0** | 0.0 | 0.0 | FAIL n10/n13/n14 |
| 1.95 | 1.15 | 85.7 | 28.0 | 66.7 | 0.0 | 0.0 | FAIL early/n10/n13/n14 |
| 1.95 | 1.17 | 85.7 | 28.0 | 83.3 | 0.0 | 0.0 | FAIL early/n10/n13/n14 |
| 1.95 | 1.19 | 100.0 | 12.0 | **33.3** | 100.0 | 0.0 | FAIL n10/n13 |
| 1.95 | 1.21 | 100.0 | 20.0 | 100.0 | 0.0 | 0.0 | FAIL n10/n13/n14 |

### Stage E — exploratory two-group combinations (outside approved scope)

These 32 runs changed two `cycle_add` groups and therefore were not eligible
under the approved one-group rule. They are retained only as diagnostic evidence.
All pairs fail. The easing pairs (`splitter 2` + `spitter 0` or
`splitter 2` + `armored 0`) pull night 13 back to 90–100%. The hardening pairs
lower night 13 but collapse night 14 to 0%. `s2t0` = splitter 2 + spitter 0;
`s2a0` = splitter 2 + armored 0; `as` = armored 2 + spitter 2; `al` = armored
2 + splitter 2; `sl` = splitter 2 + spitter 2.

| HP/DMG | Groups | n10 | n13 | n14 | n15 | Result |
|---|---|---|---:|---:|---:|---:|---|
| 1.80/1.21 | s2t0 | 64.0 | 100.0 | 68.8 | 18.2 | FAIL n13/n14/n15 |
| 1.85/1.21 | s2t0 | 64.0 | 100.0 | 62.5 | 0.0 | FAIL n13/n14 |
| 1.90/1.21 | s2t0 | 56.0 | 100.0 | 57.1 | 0.0 | FAIL n13/n14 |
| 1.90/1.19 | s2t0 | 52.0 | 100.0 | 61.5 | 0.0 | FAIL n13/n14 |
| 1.80/1.21 | s2a0 | 36.0 | 100.0 | 55.6 | 0.0 | FAIL n10/n13/n14 |
| 1.85/1.21 | s2a0 | 68.0 | 100.0 | 29.4 | 0.0 | FAIL n10/n13 |
| 1.90/1.21 | s2a0 | 60.0 | 93.3 | 57.1 | 0.0 | FAIL n13/n14 |
| 1.90/1.19 | s2a0 | 64.0 | 100.0 | 31.2 | 0.0 | FAIL n13 |
| 1.85/1.15 | s2a0 | 72.0 | 100.0 | 66.7 | 8.3 | FAIL n10/n13/n14/n15 |
| 1.85/1.17 | s2a0 | 64.0 | 100.0 | 81.2 | 7.7 | FAIL n13/n14 |
| 1.85/1.19 | s2a0 | 64.0 | 100.0 | 75.0 | 0.0 | FAIL n13/n14 |
| 1.90/1.15 | s2a0 | 64.0 | 100.0 | 62.5 | 0.0 | FAIL n13/n14 |
| 1.90/1.17 | s2a0 | 64.0 | 100.0 | 50.0 | 12.5 | FAIL n13/n14/n15 |
| 1.90/1.19 | s2a0 | 64.0 | 100.0 | 31.2 | 0.0 | FAIL n13 |
| 1.95/1.15 | s2a0 | 64.0 | 93.8 | 26.7 | 0.0 | FAIL n13 |
| 1.95/1.17 | s2a0 | 64.0 | 87.5 | 64.3 | 0.0 | FAIL n13/n14 |
| 1.95/1.19 | s2a0 | 52.0 | 100.0 | 23.1 | 0.0 | FAIL n13/n14 |
| 1.95/1.21 | s2a0 | 48.0 | 100.0 | 16.7 | 0.0 | FAIL n13/n14 |
| 1.95/1.19 | s2t0 | 44.0 | 90.9 | 60.0 | 0.0 | FAIL n10/n13/n14 |
| 1.95/1.21 | s2t0 | 44.0 | 100.0 | 54.5 | 0.0 | FAIL n10/n13/n14 |
| 1.60/1.15 | as | 72.0 | 100.0 | 66.7 | 0.0 | FAIL n10/n13/n14 |
| 1.70/1.15 | as | 68.0 | 88.2 | 66.7 | 0.0 | FAIL n10/n13/n14 |
| 1.80/1.15 | as | 48.0 | 91.7 | 45.5 | 0.0 | FAIL n13/n14 |
| 1.60/1.15 | al | 52.0 | 100.0 | 76.9 | 0.0 | FAIL n13/n14 |
| 1.70/1.15 | al | 56.0 | 85.7 | 50.0 | 0.0 | FAIL n13/n14 |
| 1.80/1.15 | al | 40.0 | 80.0 | 0.0 | 0.0 | FAIL n10/n13/n14 |
| 1.60/1.15 | sl | 84.0 | 100.0 | 85.7 | 5.6 | FAIL n10/n13/n14 |
| 1.70/1.15 | sl | 84.0 | 100.0 | 57.1 | 0.0 | FAIL n10/n13/n14 |
| 1.60/1.17 | as | 76.0 | 94.7 | 72.2 | 7.7 | FAIL n10/n13/n14 |
| 1.70/1.17 | as | 64.0 | 93.8 | 66.7 | 10.0 | FAIL n13/n14/n15 |
| 1.60/1.17 | al | 68.0 | 100.0 | 88.2 | 6.7 | FAIL n10/n13/n14 |
| 1.70/1.17 | al | 40.0 | 80.0 | 37.5 | 0.0 | FAIL n10/n13 |

### Distance and tie-break

Instruction 5 applies only to passing candidates. There were none, so no
distance winner was selected and no tie-break was reached. For diagnosis only,
the two smallest non-passing distances over nights 6–15 are 52.3 points
(1.80/1.17, splitter 2; fails night 10 and 13) and 53.0 points
(1.90/1.21, no `cycle_add`; fails night 13 only). Neither is valid under the
acceptance rule.

## Final per-night metrics

Final run, unchanged mechanics baseline (`hp_per_cycle 1.60`,
`dmg_per_cycle 1.15`, all `cycle_add` 1). 25 seeds × 3 cycles.

| Night | Cycle | Active | Passive | Active HP | Towers | Stock | Drops | Patches | Pads | Marks | Spawned |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 1 | 100.0% | 0.0% | 130.0 | 2.0 | 27.4 | 0.8 | 0.0 | 2.0 | 0.0 | 15 |
| 2 | 1 | 100.0% | 0.0% | 129.6 | 2.0 | 34.7 | 2.4 | 0.1 | 2.0 | 1.0 | 23 |
| 3 | 1 | 100.0% | 0.0% | 163.1 | 3.0 | 40.4 | 2.9 | 0.3 | 3.0 | 2.0 | 34 |
| 4 | 1 | 100.0% | 0.0% | 162.5 | 3.0 | 66.9 | 4.2 | 2.4 | 3.0 | 3.0 | 43 |
| 5 | 1 | 100.0% | 0.0% | 164.9 | 4.0 | 49.6 | 12.2 | 3.1 | 4.0 | 4.0 | 53 |
| 6 | 2 | 100.0% | 0.0% | 197.2 | 4.0 | 42.2 | 0.8 | 0.3 | 4.0 | 5.0 | 16 |
| 7 | 2 | 100.0% | 0.0% | 211.6 | 4.0 | 39.5 | 1.2 | 0.3 | 4.0 | 6.0 | 25 |
| 8 | 2 | 100.0% | 0.0% | 216.4 | 5.0 | 50.8 | 3.4 | 1.1 | 5.0 | 7.0 | 38 |
| 9 | 2 | 100.0% | 0.0% | 217.5 | 5.0 | 56.7 | 2.9 | 2.6 | 5.0 | 8.0 | 46 |
| 10 | 2 | 68.0% | 0.0% | 137.0 | 4.7 | 40.6 | 8.2 | 4.1 | 4.7 | 9.0 | 56 |
| 11 | 3 | 100.0% | 0.0% | 221.8 | 5.0 | 28.4 | 1.0 | 0.1 | 5.0 | 10.0 | 19 |
| 12 | 3 | 100.0% | 0.0% | 209.8 | 5.0 | 51.8 | 2.2 | 1.0 | 5.0 | 11.0 | 30 |
| 13 | 3 | 100.0% | 0.0% | 234.8 | 5.0 | 40.6 | 4.8 | 2.2 | 5.0 | 12.0 | 41 |
| 14 | 3 | 100.0% | 0.0% | 236.2 | 5.0 | 41.3 | 6.4 | 2.2 | 5.0 | 13.0 | 49 |
| 15 | 3 | 11.8% | 0.0% | 82.0 | 5.0 | 23.4 | 4.3 | 2.0 | 5.0 | 14.0 | 59 |

Cycle-1 wave totals are unchanged at 15 / 23 / 34 / 43 / 53. With the wave
table untouched, the full totals remain cycle 2 = 16 / 25 / 38 / 46 / 56 and
cycle 3 = 19 / 30 / 41 / 49 / 59.

## Persistence and economy checks

| Check | Result |
|---|---|
| Cycle rollover towers kept | **44/44** (target: all) PASS |
| Pads standing per active night | 4.0 |
| Pads equal towers on active nights | yes; no `pads != towers` warning |
| Padless active runs | 0; no `HARNESS BUG` warning |
| Cycle 1 totals | 15 / 23 / 34 / 43 / 53 unchanged |
| Cycle 2 night 1 active | 100.0% |
| Cycle 1 night 4 active | 100.0% |
| Cycle 1 night 5 (first Widow) | 100.0% |
| Marks bought by night 15 | 14 (the daily lock, unchanged) |
| Lowest stock at any night | 23.4 on night 15 |
| Passive marks bought | 0 |
| Control-arm marks bought | 0 |
| Manual salvage | untouched; no code or data change |
| Merchant prices / offers | untouched |
| Drops / patches | 0.8–12.2 / 0.1–4.1 per night, unchanged model |

Cycle 2 night 1 stock is 42.2 and cycle 3 night 1 stock is 28.4; the reset plus
capped dawn cache remains in force. Persistence is proven by the occupied pads
carried across both rollovers and the 44/44 tower match, not by a tower count
increase: the active plan spends the carried slots on upgrades, and the
late-cycle pads read 5.0.

## Fang Mark sweep

Final: 25 seeds × 3 cycles for control and marks-enabled; 10 seeds × 1 cycle
per ablation, mark held at cap.

| Arm | Seeds | Survival nights | Worst night vs control |
|---|---:|---:|---|
| Control (no marks) | 25 | 299 | — |
| Marks enabled | 25 | 312 | night 14: +13.3 points |

| Mark | Family | Survived | Worst night | Delta | Widow time | Verdict |
|---|---|---:|---:|---:|---:|---|
| CINDER FANG | bite | 50 | 1 | +0.0 | −3.2% | PASS |
| ECHO STEP | dash | 50 | 1 | +0.0 | −1.0% | PASS |
| GUARD | survival | 50 | 1 | +0.0 | −1.0% | PASS |
| RED TOOTH | bite | 50 | 1 | +0.0 | −4.3% | PASS |
| REGROW | survival | 50 | 1 | +0.0 | −0.9% | PASS |
| SCAVENGE | survival | 50 | 1 | +0.0 | −3.5% | PASS |
| SILK-SEVER | dash | 50 | 1 | +0.0 | +0.0% | PASS |
| THORNCOAT | dash | 49 | 1 | +0.0 | −2.6% | PASS |
| WIDE FANG | bite | 50 | 1 | +0.0 | −1.8% | PASS |
| WIDOW'S BROOD | widow | 50 | 1 | +0.0 | −1.8% | PASS |
| WIDOW'S KISS | widow | 50 | 1 | +0.0 | −1.1% | PASS |
| WIDOW'S VEIL | widow | 50 | 1 | +0.0 | −3.4% | PASS |

Per-mark gate: **PASS** (12/12). Party arm: night 14 +13.3 points, report-only,
unchanged interpretation from v1.5. Thresholds: survival delta ≤ 15 points on
any night; Widow kill-time shift ≤ 25%.

## Final values

| Lever | Final | Change |
|---|---|---|
| `enemy.hp_per_cycle` | **1.60** | none |
| `enemy.dmg_per_cycle` | **1.15** | none |
| `enemy.hp_per_night` | 1.16 | none |
| `enemy.dmg_per_night` | 0.05 | none |
| `enemy.speed_per_night` / `speed_cap` | 0.02 / 1.25 | none |
| `waves.night_1_2_scale` | 1.0 | none |
| armored `cycle_add` | 1 | none |
| spitter `cycle_add` | 1 | none |
| splitter `cycle_add` | 1 | none |
| Cycle-1 totals | 15 / 23 / 34 / 43 / 53 | none |
| Boss, tower/enemy base stats, drops, merchant, marks, economy, manual salvage | unchanged | none |

`data/difficulty.json` and `data/waves.json` are unchanged. Because
`cycle_add` did not change, `tests/unit/waves_test.gd` was not modified; its
cycle-1 totals remain the guard.

## Tests

Command:

```bash
./run.sh --headless res://tests/test_runner.tscn
```

Two runs were needed because the first sandbox blocked Godot's `user://` save
files:

- `/tmp/emberfang-tests-v1.7.txt` — sandboxed run; exited 1 with 99 save-write
  failures, all `could not open save temp file` (no gameplay or scaling
  assertion failures).
- `/tmp/emberfang-tests-v1.7-escalated.txt` — same suite with Godot user-data
  write access; **2384 checks, 0 failures**, exit 0.

`tests/unit/difficulty_scaling_test.gd` now reads `hp_per_night`,
`dmg_per_night`, `speed_per_night`, `hp_per_cycle`, `dmg_per_cycle` and
`speed_cap` from `data/difficulty.json`, checks the night-5 speed cap, and
checks compounded cycle 3 instead of restating the old literals.

## Limitations

- **The curve is not accepted.** Four target rows fail; the data was left at
  the mechanics baseline because the approved search produced no passing
  candidate. A design decision is required before v1.7 can close.
- **Night 13 is discontinuous at 25 seeds.** Survival jumps from 33.3% to
  66.7% between adjacent approved points (and from 25.0% to 86.7% in other
  pairs). The 36–48% band is narrower than the harness's observable steps.
- **Retries vary the denominator.** A tent loss rewinds to the cycle
  checkpoint, so later-night percentages are per attempt, not per unique run.
  This is why some candidates show night 14 above night 13.
- **No manual playthrough** was performed for v1.7. The report is a headless
  policy reading.
- **Party arm is report-only** and is not a gate; the per-mark gate is the
  registered bound.
- **No commit** was made. The working tree contains other agents' v1.7
  persistence and test changes; this report does not claim them as its own.
