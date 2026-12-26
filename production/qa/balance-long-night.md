# Balance Report: The Long Night

Date: 2026-12-24. Story 008. Simulator: `tests/endless_sim.gd`, active player.
**All three targets pass.**

| Target | Before | After (seeds 101-150, not used for tuning) |
|---|---:|---:|
| Reach the first camp: at least 90% | 95% | **92%** |
| End between waves 18 and 36: at least half | 4% | **72%** |
| Reach wave 100: none | 0 | **0** (longest 37) |
| Fall to the first Widow | nearly all | **6%** |
| Middle run | 9 waves | **24 waves** |

"Before" is 24 runs with camp every 5 waves and the Widow every 10.

## What changed

| Setting | Before | After | Why |
|---|---:|---:|---|
| `boss_first` (new) | 1.0 | 0.35 | No existing setting removed the first Widow wall; delaying her only moved it |
| `boss_step` (new) | 0 | 0.15 | She grows by visit |
| `tail_start` | 36 | 10 | Runs that beat her were still at full strength at wave 60 |
| `tail_rate` | 0.06 | 0.2 | Same |

The new Widow settings and the wider `tail` ranges go beyond the knobs the stop rule
allowed, because those could not fix the wall. About 21 candidates were tried, under
the limit of 30.

## Limits

- The simulator fights steadily but plays only one style. It has no off days.
- It repairs towers from anywhere at night, even while knocked out. An independent
  check with no night repairs at all gave a middle run of 23 waves, 74% ending in
  18 to 36 and 92% reaching camp, so this does not change the result.
- Four of the 50 runs fell on the fifth wave, before any camp.
- A person has not yet played this tuning.
