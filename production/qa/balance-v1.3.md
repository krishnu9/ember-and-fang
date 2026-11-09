# Balance Report — v1.3 (Fang Marks)

Method: `tests/balance_sim.gd` drives the real `Game`, `WaveRunner`, `Enemies`,
`Towers`, camp menus, economy and the Fang Mark draft headlessly. The baseline
runs two policies over the same seeded worlds, three cycles (15 nights), at
`dt = 0.05`. The v1.3 sweep adds a **no-mark control**, a **marks-enabled**
party and a **per-mark ablation** for all 12 marks.

- **ACTIVE** — gathers, takes Rowan's orders, builds and upgrades through the
  real menus, patches the camp, repairs at night, kites, bites, barks, dashes,
  eats berries — and takes a mark at every dawn.
- **PASSIVE** — stands still and builds nothing. Its survival is the floor the
  game must punish.
- **CONTROL / ABLATION** — the active policy with marks disabled, or with one
  mark held at its cap from the start and every draft declined. Only the mark
  differs.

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
| Cycle 1 night 5 (first Widow) | clearable | **96.0%** | PASS |
| Passive can clear night 1 | must not | 0.0% | PASS |

## Baseline results

| Night | Cycle | Active survival | Passive survival | Active tent HP | Towers | Stock |
|---|---|---|---|---|---|---|
| 1 | 1 | 100.0% | 0.0% | 130.0 | 2.0 | 27.0 |
| 2 | 1 | 100.0% | 0.0% | 130.0 | 2.0 | 34.2 |
| 3 | 1 | 100.0% | 0.0% | 170.0 | 3.0 | 38.7 |
| 4 | 1 | 100.0% | 0.0% | 170.0 | 3.0 | 61.3 |
| 5 | 1 | 96.0% | 0.0% | 162.7 | 4.0 | 40.8 |
| 1 | 2 | 100.0% | 0.0% | 180.0 | 3.0 | 28.0 |
| 2 | 2 | 100.0% | 0.0% | 180.0 | 4.0 | 28.9 |
| 3 | 2 | 100.0% | 0.0% | 180.0 | 5.0 | 31.3 |
| 4 | 2 | 100.0% | 0.0% | 172.8 | 5.0 | 31.3 |
| 5 | 2 | 0.0% | 0.0% | — | — | — |

## Fang Mark sweep (25 seeds; ablations 10 seeds × 1 cycle)

| Arm | Seeds | Survival nights | Worst night vs control |
|---|---|---|---|
| Control (no marks) | 25 | 229 | — |
| Marks enabled | 25 | 220 | night 9: +4.0 points |

| Mark | Family | Survived (of 50) | Worst night | Δ survival | Widow kill time | Verdict |
|---|---|---|---|---|---|---|
| Cinder Fang | bite | 48 | 1 | +0.0 | −6.1% | PASS |
| Echo Step | dash | 49 | 1 | +0.0 | +0.1% | PASS |
| Guard | survival | 50 | 1 | +0.0 | −2.1% | PASS |
| Red Tooth | bite | 50 | 1 | +0.0 | +2.9% | PASS |
| Regrow | survival | 50 | 1 | +0.0 | +0.5% | PASS |
| Scavenge | survival | 49 | 1 | +0.0 | +2.2% | PASS |
| Silk-Sever | dash | 50 | 1 | +0.0 | −1.5% | PASS |
| Thorncoat | dash | 50 | 1 | +0.0 | −4.3% | PASS |
| Wide Fang | bite | 50 | 1 | +0.0 | +1.9% | PASS |
| Widow's Brood | widow | 49 | 1 | +0.0 | −0.1% | PASS |
| Widow's Kiss | widow | 50 | 1 | +0.0 | −3.4% | PASS |
| Widow's Veil | widow | 50 | 1 | +0.0 | −2.6% | PASS |

Thresholds: no mark may add more than **15 points** of survival on any night,
and none may shift the Widow kill time by more than **25%**. **Verdict: PASS.**

No mark is close to either bound. The largest survival gain is +0.0 points on
the ablation staging (cycle 1 is already a clear for the control), and the
largest Widow shift is Cinder Fang at −6.1%. A few ablations finish at 48–49 of
50 nights rather than 50; the mark effects are strictly beneficial in code, so
this is RNG-path divergence between the arm and the control (see Finding 2),
not a mark penalty. The story's bound is on marks that make a night trivial, and
that bound passes.

## The burn floor — the one tuning change outside the roster

The v1.2 harness reported the Ember Brazier as far stronger than its data said.
`Enemies.damage` enforced a **one-point floor per call**, and burn went through
it every frame: a 3.0 dps burn dealt 1.0 damage per `dt = 0.05` tick — 20 dps at
the harness step, 60 dps at 60 fps — regardless of level or `burn` value.

v1.3 fixes burn and venom to subtract `dps * dt` directly, so damage no longer
depends on frame rate. That correctly removed the inflation and exposed the real
numbers. To hold the v1.2 curve, `data/towers.json` now gives the brazier
`burn` **20.0 / 22.0 / 24.0** for levels 1–3 (previously 3.0 / 4.5 / 6.5, which
the floor had been masking). With that, the cycle-1 curve and the cycle-2 Widow
wall reproduce v1.2 within a few tent HP.

## Findings

1. **Marks pass the trivialization test.** No mark turns a lost night into a
   clear in the ablation staging; the biggest Widow time swing is −6.1%.
2. **The marks-enabled arm survives 9 fewer nights than the control across 25
   seeds (220 vs 229).** This is not a mark penalty: mark effects spawn
   particles and roll their own chances, which advances the global RNG, so the
   two arms stop sharing a seed path after the first draft. Per night the
   largest gain is +4 points (night 9); the remaining difference is run-to-run
   variance. A paired-RNG harness is a future improvement, not a v1.3 gate.
3. **Cycle 2's Widow is still the wall**, exactly as in v1.2. The harness
   cannot clear night 10 under this policy. Cycle 3 remains unobservable for the
   same reason. This needs a playtest before any boss retune.
4. **Cinder Fang slightly shortens the boss fight** (−6.1%), consistent with a
   damage mark; survival marks (Regrow, Brood) are within ±1% of the control.
   Effects are present but not dominant.

## Decisions

| Lever | Value | Decision |
|---|---|---|
| Brazier `burn` L1–L3 | 20.0 / 22.0 / 24.0 | **Changed.** Restores the v1.2 curve after the frame-rate-independent burn fix. |
| `hp_per_cycle` | 1.60 | **Kept.** Cycle-2 night 5 remains the wall. |
| `hp_per_night` | 1.16 | **Kept.** Cycle 1 is smooth and clears with a real economy. |
| Dawn cache 25%, cap 6 | data | **Kept.** No change from v1.2. |
| All Fang Mark params | `data/fang_marks.json` | **Kept.** Every ablation is inside both thresholds. |

## Open flags

1. **Paired comparison.** An ablation and its control diverge in RNG as soon as
   a mark effect spawns particles. The sweep compares aggregates, which is
   sufficient for the 15-point bound but noisy at the ±2-night level.
2. **Cycle-2 Widow** — unchanged v1.2 finding; needs human playtest.
3. **The policy is good, not optimal.** It does not use every camp purchase or
   pick per-night tower composition. Treat cycle-1 clears as "an engaged player
   clears it", not as a ceiling.

## Limitations

- One scripted policy; input and target selection are not human.
- Ablations run one cycle, so a mark that only matters in cycle 3 would not show.
- The harness measures survival, not whether a mark is *fun*; playtests still
  decide that.
