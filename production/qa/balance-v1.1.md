# Balance Report — v1.1

Method: `tests/balance_sim.gd` drives the real `Game`, `WaveRunner`, `Enemies`
and `Towers` code headlessly with input disabled and a fixed build policy.
50 seeds, `dt = 0.05`, nights 1–5.

Reproduce:

```bash
./run.sh --headless res://tests/balance_sim.tscn -- --seeds=50
```

## Limitations

- The policy is **given unlimited materials** and never repairs towers, so this
  measures the combat ceiling, not real economy pressure.
- The dog engages the nearest enemy but never dashes or retreats.
- Berry healing is not exercised.
- Read the numbers as *relative* night-to-night difficulty, not as a prediction
  of player win rate.

## Before — double-exponential boss scaling

`Enemy._init` applied `1.16^(n−1)` to every enemy and then a second
`1.1^(n−1)` to the boss.

| Night | Survival | Avg tent HP | Avg time |
|---|---|---|---|
| 1 | 100% | 130.0 | 57.4s |
| 2 | 100% | 125.6 | 50.2s |
| 3 | 100% | 100.0 | 54.8s |
| 4 | 100% | 108.7 | 56.3s |
| 5 | **28%** | 44.1 | 81.3s |

Flag: night 5 dropped 72 points from night 4.

## After — single exponential for every enemy

The extra boss multiplier was removed. Base boss HP stays 460; the Widow now
scales exactly like every other enemy.

| Night | Survival | Avg tent HP | Avg time |
|---|---|---|---|
| 1 | 100% | 130.0 | 57.4s |
| 2 | 100% | 125.6 | 50.2s |
| 3 | 100% | 100.0 | 54.8s |
| 4 | 100% | 108.7 | 56.3s |
| 5 | **50%** | 60.6 | 75.3s |

## Decisions

| Curve | Decision |
|---|---|
| Boss double exponential | **Changed** — removed. Night 5 survival 28% → 50%. |
| `1.16^(n−1)` enemy HP | **Confirmed** — smooth growth on nights 1–4. |
| `+5%` enemy damage per night | **Confirmed** — no separate cliff observed. |
| `1.25` speed cap | **Confirmed** — reached late, no discontinuity. |
| Berry supply | **Not exercised** by this harness; see `economy-brief.md`. |

## Open flag

Night 5 still drops 50 points below night 4. That is the intended finale spike,
but 50% survival under an *unlimited-resource* policy is harsher than it looks.
Do not tune it further from simulation alone — validate it in the story 006
playtest first.

Nights 1–4 reading 100% is expected for a combat-only harness; the real
constraint on those nights is gathering time and materials, not tower DPS.

## v1.1 content pass — spitter, splitter, lantern

After story 005 added two enemies and a support tower, the harness policy now
includes a lantern and the autopilot heals with berries.

| Night | Survival | Avg tent HP |
|---|---|---|
| 1 | 100% | 130.0 |
| 2 | 100% | 125.2 |
| 3 | 82.5% | 124.3 |
| 4 | 100% | 123.9 |
| 5 | **63.6%** | 112.1 |

Changes made:
- Spitters enter in wave 3 only (removing the wave-2 spitter took night 3 from
  70% to 82.5%).
- Spitter damage 6 → 4 and cooldown 2.0 → 2.4s; they support a wave rather than
  race the dog to zero.
- Splitter count `0.5 × night` from night 4, so night 5 brings two, not five.

Still flagged: night 5 is 36 points below night 4. That is the intended finale
spike; validate in the story 006 playtest.

Limitations unchanged: unlimited build materials, stationary dog, no retreat.
These numbers are a combat ceiling, not a predicted win rate.
