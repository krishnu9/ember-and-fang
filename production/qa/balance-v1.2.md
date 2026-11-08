# Balance Report — v1.2

Method: `tests/balance_sim.gd` drives the real `Game`, `WaveRunner`, `Enemies`,
`Towers`, camp menus and economy code headlessly. It runs two policies over the
same seeded worlds, three cycles (15 nights), at `dt = 0.05`:

- **ACTIVE** — gathers with Sir Pip, takes Rowan's orders, builds through
  `Game.try_build`, upgrades towers, patches and improves the camp, repairs at
  night, kites, bites, barks, dashes and eats berries.
- **PASSIVE** — stands still and builds nothing. Its survival is the floor the
  game must punish.

Reproduce:

```bash
./run.sh --headless res://tests/balance_sim.tscn -- --seeds=25
```

## Acceptance

| Criterion | Target | Measured (25 seeds) | Result |
|---|---|---|---|
| Passive survival, nights 2–4 | under 40% | **0.0%** | PASS |
| Active survival, nights 2–4 | over 70% | **100.0%** | PASS |
| Cycle 2 night 1 vs cycle 1 night 4.5 | comparable | both 100% | PASS |
| Passive can clear night 1 | must not | 0.0% | PASS |

## Results

| Night | Cycle | Active survival | Passive survival | Active tent HP | Towers | Stock |
|---|---|---|---|---|---|---|
| 1 | 1 | 100.0% | 0.0% | 130.0 | 2.0 | 27.0 |
| 2 | 1 | 100.0% | 0.0% | 130.0 | 2.0 | 34.4 |
| 3 | 1 | 100.0% | 0.0% | 170.0 | 3.0 | 36.9 |
| 4 | 1 | 100.0% | 0.0% | 170.0 | 3.0 | 58.1 |
| 5 | 1 | **100.0%** | 0.0% | **141.6** | 4.0 | 44.0 |
| 1 | 2 | 100.0% | 0.0% | 184.4 | 3.0 | 28.0 |
| 2 | 2 | 100.0% | 0.0% | 184.4 | 4.0 | 29.5 |
| 3 | 2 | 100.0% | 0.0% | 184.4 | 5.0 | 31.5 |
| 4 | 2 | 92.0% | 0.0% | 171.0 | 4.6 | 31.5 |
| 5 | 2 | **0.0%** | 0.0% | — | — | — |

Notes:

- **Cycle 1 is the learning clear.** All five nights survive, but the tent's
  average HP drops from 170 to 142 on night 5 — the finale is felt without
  being a coin flip.
- **Cycle 2 ramps before the boss.** Nights 1–3 survive untouched, night 4
  starts costing tents (92%), and night 5 — the second Widow — is the wall.
- **Passive never clears night 1.** Standing still is not a strategy any more.
- **Cycle 3 is not observable under this policy** because no run survives the
  cycle-2 Widow. That is a finding, not missing data.

## Decisions

| Lever | Value | Decision |
|---|---|---|
| `hp_per_cycle` | 1.60 | **Kept.** Cycle 2 night 1 reads like cycle 1 night 4.5, as intended. |
| `hp_per_night` | 1.16 | **Kept.** Cycle 1 curve is smooth and clears with a real economy. |
| `dmg_per_night` / `dmg_per_cycle` | 0.05 / 1.15 | **Kept.** No damage cliff observed before the boss. |
| Slots 2 → 5, awards on 2/4/5 | data | **Kept.** The budget binds early and pays off by cycle 2. |
| Start stock 6/3/2/2, wood 3 charges | data | **Kept.** Two towers are affordable on day 1, not three. |
| Dawn cache 25%, cap 6 | data | **Kept.** Carries a little value across the boundary without trivializing it. |
| Widow phase 2 (3 summons / 5 s) | data | **Flagged.** See below. |

## Open flags

1. **The cycle-2 Widow is the current wall.** At 1332 HP (460 × 1.16⁴ × 1.6)
   with 3 brood every 5 seconds, the harness policy cannot kill her before the
   tent falls. This matches the design intent of "far more powerful", but a
   human player with better kiting and ability timing may or may not clear it —
   it needs a playtest before the next tuning pass. If it is retuned, change
   `phase2_summons`, `phase2_interval` or `hp_per_cycle` in
   `data/difficulty.json`, never a hardcoded cap.
2. **Cycle-2 losses rewind rather than end the run.** The harness counts a
   rewind as a lost night. A human keeps retrying cycle 2 from its dawn
   checkpoint, so a 0% harness rate is not a 0% human rate.
3. **The policy is good, not optimal.** It does not traverse obstacles
   perfectly, does not use every camp purchase, and does not choose per-night
   tower composition. Treat its 100% cycle-1 result as "an engaged player
   clears it", not as the ceiling.

## Limitations

- The harness reads the simulation, not a person: input is scripted and the
  sword's aim is the nearest enemy.
- Berry healing is exercised, but the policy only eats below 45% HP.
- One policy cannot cover every build; a different composition may beat the
  cycle-2 Widow where this one does not.
