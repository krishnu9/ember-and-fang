# Balance Check: Combat — Fang Marks and tower damage (v1.3)

**Date**: 2026-11-09
**Domain**: Combat (marks + towers against the enemy HP curve)
**Inputs used**: `data/fang_marks.json`, `data/towers.json`, `data/enemies.json`,
`data/difficulty.json`, `data/waves.json`, `design/game-brief.md`,
`design/combat-brief.md`, `production/qa/balance-v1.3.md`
**Inputs absent**: `design/registry/entities.yaml` (absent — it is an empty stub
until `/design-system` runs), `design/gdd/` (absent by design at
`workflow: minimal`; `design/game-brief.md` is the design record, so no GDD
section could be consulted for per-value target ranges).
**Data path note**: the skill's default `assets/data/` does not exist in this
project; values live in `data/` at the repo root.

## Health Summary: CONCERNS

No degenerate strategy was observed in play — the marks are inside their
pre-registered bounds and the scripted policy clears 96% of first-Widow nights —
but two tuning concerns are visible in the data: the Ember Brazier outscores the
Arrow Tower on paper at every tier, and the cycle-2 Widow remains a hard wall.

## Data Sources Analyzed

| Input | Status |
|---|---|
| `data/fang_marks.json` | FOUND — 12 marks, 4 families |
| `data/towers.json` | FOUND — 4 towers × 3 levels |
| `data/enemies.json` | FOUND — 6 enemy types |
| `data/difficulty.json` | FOUND — HP/damage/cycle curves |
| `data/waves.json` | FOUND — composition per wave |
| `design/game-brief.md` | FOUND — states the v1.3 bounds (15 points survival, 25% boss time) |
| `production/qa/balance-v1.3.md` | FOUND — measured sweep, 25 seeds × 3 cycles |
| `design/combat-brief.md` | FOUND — reverse-documented combat formulas |
| `design/registry/entities.yaml` | ABSENT — no registry constants to judge against |
| `design/gdd/` | ABSENT — not required at `workflow: minimal` |

## Outliers Detected

| Item/Value | Expected Range | Actual | Issue |
|---|---|---|---|
| Fang Mark survival effect | ≤ +15 points on any night (brief) | max +0.0 points (ablation, 10 seeds) | none — PASS |
| Fang Mark Widow kill-time shift | ≤ ±25% (brief) | worst −6.1% (Cinder Fang) | none — PASS |
| Passive survival, nights 2–4 | under 40% (v1.3 acceptance) | 0.0% (25 seeds) | none — PASS |
| Active survival, nights 2–4 | over 70% (v1.3 acceptance) | 100.0% (25 seeds) | none — PASS |
| Cycle-1 night 5 (first Widow) | clearable (acceptance) | 96.0% | none — PASS |
| Cycle-2 night 5 (second Widow) | clearable | 0.0% — no run reached it | wall, unchanged from v1.2 |

## Tower DPS (derived from `data/towers.json`)

Single-target, no camp upgrades, no Lantern support, before armor. Brazier fires
at `rate` shots/second and its burn is refreshed on every hit; because
`burnTime > 1/rate` at all three levels the burn is continuous while the tower
keeps firing (verified in `scripts/core/towers.gd:155-212, 286-287`).

| Tower | L1 | L2 | L3 | Notes |
|---|---|---|---|---|
| Arrow | 10.4 | 18.9 | 31.0 | single target, fast bolt (300 px/s) |
| Ember Brazier | **26.2** | **32.8** | **42.0** | splash 22/27/33 applies the same direct hit **and** burn to every enemy in radius |
| Bramble Patch | 2.1 | 2.4 | 3.0 | per enemy in radius, ignores armor, slows |
| Warden's Lantern | — | — | — | +15% / +25% / +35% fire rate to nearby towers |

Cost for comparison: Arrow L1 is 12 wood / 4 stone; Brazier L1 is 6 wood / 10
stone / 1 herb.

**Against the Widow (armor 4)** the gap widens: the burn ignores armor, so
Brazier L1 delivers ≈ 23.7 dps (20 burn + 6 direct) to Arrow L1's ≈ 5.8 dps
after armor.

This is a **paper dominance**, not an observed one: Arrow has more range and a
projectile that tracks at twice the speed, Brazier needs stone that early nights
are short of, and a lobbed splash misses fast Skitterers. But the numbers are far
enough apart (2.5× at L1) that a Brazier-heavy build is plausibly the correct
default and the Arrow's only role is range.

## Degenerate Strategies Found

None confirmed. The harness policy does not compare tower compositions, so a
Brazier-only strategy has not been tested; the concern above is arithmetic from
the data, not a simulation result. There is no infinite resource loop in the
marks or towers (burn refreshes rather than stacks; `widows_brood` is a 20%
chance at 8 HP).

## Progression Analysis

HP multipliers from `data/difficulty.json` (`hp_per_night` 1.16,
`hp_per_cycle` 1.6) with the boss's extra ×1.1 per night:

| Night | Normal enemy HP × | Boss HP (from 460) |
|---|---|---|
| 1 | 1.00 | — |
| 5 | 1.81 | 1,219 |
| 10 | 3.80 | 4,124 |

The base bite is 9 damage at 0.34 s cooldown with a 14% ×2 crit — ≈ 30 dps —
before towers and marks. So a single Widow at night 10 is a 2-minute-plus fight
for the player alone; it has to be won with towers, which is what the harness's
cycle-2 wall reflects. No dead zone appears inside cycle 1 (every night clears
at 96–100%). The wall sits precisely on the cycle boundary, where
`hp_per_cycle` 1.6 multiplies on top of the per-night curve — that is a step, not
a ramp, and it is the one place the curve is not smooth.

## Recommendations

| Priority | Issue | Suggested Fix | Impact |
|---|---|---|---|
| P1 | Brazier outscores Arrow 1.4–2.5× on paper, and more against armored targets | Before changing data, extend the harness policy to compare an Arrow-heavy and a Brazier-heavy build on the same seeds. Retune only if the Brazier build wins the same measure the sweep uses. | Would confirm or dismiss a real dominance gap with evidence instead of paper DPS |
| P2 | Cycle-2 Widow is a hard wall (0% of 25 seeds reach it) | Playtest first. If it holds up, the lever is `hp_per_cycle` (1.6), not the per-night curve — the step is the problem. | Unblocks cycles 2–3 for measurement |
| P3 | No stated target ranges for tower DPS | Record per-tier DPS targets in `design/game-brief.md` so the next balance-check can judge values instead of only comparing them | Turns comparisons into pass/fail rows |
| P4 | Cycle-3 content is unobservable behind the cycle-2 wall | Treat as a consequence of P2; no independent tuning | — |

## Values That Need Attention

- **Ember Brazier `burn` 20 / 22 / 24** — no stated range; not judged. It was set
  by the v1.3 frame-rate fix to restore the v1.2 harness curve, and it is lower
  than what the real v1.2 build delivered (the one-point-per-call floor made it
  ≈ 60 dps at 60 fps). Any decrease here changes measured difficulty; any
  increase risks trivialising armored waves. Related: `splash` 22/27/33,
  `damage` 10/15/22.
- **Arrow `dmg` 9 / 14 / 20** — no stated range; not judged. Its role is range
  and reliability, which the data does not encode.
- **`hp_per_cycle` 1.6** — kept in v1.3; the cycle-boundary step it creates is
  the cycle-2 wall.

## Verdict

**CONCERNS** — nothing in the roster or the curve is degenerate, and the marks
pass every pre-registered bound. The two open items (Brazier/Arrow dominance,
cycle-2 boss step) need a harness change and a playtest respectively, not an
immediate data edit.
