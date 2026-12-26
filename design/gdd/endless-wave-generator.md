# Endless Wave Generator

> Authoring guidance: .claude/docs/templates/guidance/game-design-document-guide.md (load per-section as you author — do not read entirely).

> **Status**: In Design
> **Author**: Krishnu Pradhan + Claude Code
> **Last Updated**: 2026-12-06
> **Last Verified**: 2026-12-06
> **Implements Pillar**: Endless Pillar 4 (Escalation by new problems); supports Pillar 1 (The night never resets)

## Summary

The Endless Wave Generator is the content engine of The Long Night. It composes
every wave of an endless run from **authored shapes** in
`data/endless_waves.json` and scales them with a **bounded, sub-exponential**
difficulty curve, so no wave is ever impossible by arithmetic and pressure must
come from new problems rather than bigger numbers. It is a pure function of
`(wave_index, seed)` — it holds no run state, which is what makes the mode's
difficulty sweepable and its suite deterministic. It replaces the campaign's
wave model for this mode only: `data/waves.json` and
`WaveRunner.build_waves(n, cycle)` stay byte-identical.

The design's load-bearing choice is the bounded curve. The campaign curve
(`scripts/core/enemy.gd:57`) reaches roughly 17× base HP at night 20 and 326× at
night 40, which ends every run by arithmetic rather than by play. Endless
instead decelerates toward a ceiling — `hp_ceil` 6, `count_ceil` 3, `dmg_ceil` 3,
`speed_mul` a flat 1.0 — giving a worst-case threat of about 18× a wave-1
equivalent, reached asymptotically. Because the numbers saturate, escalation is
carried by shape bands (R3) and by system 39's endless-only enemy, which is
endless Pillar 4's requirement.

The cost of that choice is named rather than hidden: a saturating curve plus
flat speed means a very strong late camp could in principle stall forever. The
intended answer is shape variety and 39, and AC24 exists to prove it with the
sweep rather than assume it.

> **Quick reference** — Layer: `Endless (mode-scoped)` · Priority: `Endless (v1.8) — MVP` · Key deps: `4 Game Data, 11 Enemy Behaviour, 12 Waves, 35 Endless Mode Shell (all undesigned)`

> **Quick reference** — Layer: `Endless (mode-scoped)` · Priority: `Endless (v1.8) — MVP` · Key deps: `4 Game Data, 11 Enemy Behaviour, 12 Waves, 35 Endless Mode Shell`

## Overview

The Endless Wave Generator decides what arrives, from where, and how hard it
hits, for every wave of a Long Night run — with no night cap and no campaign
cycle to reset it. It is a data layer the player never touches directly: they
never choose a wave, they only survive one. What they feel is its output. Every
wave is the night's content, so the generator *is* the mode's difficulty, its
variety, and the reason a run ends where it ends.

It exists because the campaign's wave model cannot carry an endless run. Two
limits in the shipped game force it:

- **No new wave shape past night 5.** `data/waves.json` defines exactly three
  waves, replayed every night with counts scaled by `base + per_night * n`. Past
  night 5 the shapes repeat; only the numbers grow. Endless Pillar 4 requires
  escalation by *new problems*, so count scaling alone cannot satisfy it.
- **The campaign difficulty curve explodes.** `scripts/core/enemy.gd:57`
  multiplies `hp_per_night^n` by `hp_per_cycle^(cycle-1)`, reaching roughly 17×
  base HP at night 20 and 340× at night 40. That curve ends every run by
  arithmetic rather than by play, so this system owns its own bounded curve
  instead of reusing it.

The generator composes each wave from **authored shapes** — deliberate problems
such as "armoured lead, fast tail, two gates" — drawn from a new endless data
table, and applies a **bounded, sub-exponential** difficulty curve that
decelerates toward a ceiling. Because the curve saturates, late waves cannot
become impossible through numbers alone; pressure has to come from shape
variety and from system 39's endless-only enemy. That is the design's
load-bearing choice, and it is what makes an unbounded run fair.

Without this system the mode has no content past the campaign's five nights and
no way to be scored: system 40 counts waves, and there would be nothing to count
beyond a repeating trio.

## Detailed Design

### Core Rules

**R1 — A wave is an authored shape plus the curve.** Every endless wave is one
shape from `data/endless_waves.json`, with its group counts and enemy stats
scaled by the bounded curve (Section D). A shape names its own problem: which
gates open, which enemy types lead, and how they interleave. The generator never
invents a shape at runtime.

**R2 — The wave index is global and unbounded.** Endless waves are numbered 1, 2,
3… for the whole run, with no night boundary and no cycle rollover. There is no
cap and no "final wave". This index is the run's score, owned by system 40.

**R3 — Shapes are drawn from a banded pool, seeded and without immediate
repeat.** Each shape declares a `min_wave` and `max_wave` band. Wave *n* draws
from shapes whose band contains *n*, using a seeded stream, and may not repeat
the shape used at wave *n-1*. Bands are how the mode escalates by new problems:
early waves can only draw simple shapes, later waves unlock harder ones.

**R4 — Counts scale with the bounded curve, never past it.** Each group's count
is `shape_count * count_scale(n)`, where `count_scale` decelerates toward a
ceiling (F2). No shape may exceed its own declared `max_count`.

**R5 — Enemy stats come from the endless curve, supplied at spawn.** The
generator computes `hp_mul`, `dmg_mul` and `speed_mul` for wave *n* and passes
them to the spawn call as explicit multipliers. **It never reuses
`hp_per_night` or `hp_per_cycle`.**

> **Interface (decided 2026-12-06):** 11 Enemy Behaviour's `Enemy._init`
> (`scripts/core/enemy.gd:52`) gains an **optional** multiplier argument. When
> absent, it computes campaign scaling exactly as it does today, so the campaign
> path is provably unchanged. When present, the endless multipliers are used
> instead. 36 owns the curve as a pure function the harness can test with no
> `Game` instance.

**R6 — Gates are named per shape, from the four that exist.** A shape lists its
gates as indices into the world's four gates (north, south, west, east, lanes
0–3 per `scripts/core/world_layout.gd`). A shape may not name a gate that does
not exist, and may not name zero gates.

**R7 — The boss arrives on an authored cadence, not `every: 5`.** A shape
declares `boss: true`; the generator schedules a boss shape at a fixed wave
interval (F4). The campaign's `every: 5` night rule does not apply, because
endless has no nights.

**R8 — The campaign wave path is untouched.** `WaveRunner.build_waves(n, cycle)`
and `data/waves.json` stay byte-identical. Endless composition is a separate
entry point that 12 calls only when the run is endless.

**R9 — No enemy is ever counted to the player.** Wave banners show the wave
number and the shape's authored flavour line only, never a composition or a
count. This carries forward the shipped v1.4 rule.

**R10 — Composition is a pure function of `(wave_index, seed)`.** The generator
holds no mutable run state of its own. Same inputs, same wave — which is what
makes the sweep reproducible and the suite deterministic.

### States and Transitions

**This system is deliberately stateless.** It exposes
`compose(wave_index, seed) -> wave` and nothing else. The runtime wave state
machine — intermission, spawning, waiting, cleared — belongs to 12 Waves and is
not duplicated here. The only state adjacent to this system is the run's wave
counter, owned by 40.

| From | Event | To | Effect |
|------|-------|-------|--------|
| — | `compose(n, seed)` called | Composed | Returns a wave dictionary; no state retained |
| Composed | wave scheduled by 12 | — | 12 owns spawn and clear; 36 is not called again until the next wave |
| — | `compose` called with a band that has no eligible shape | Empty | Falls back per E3; never returns an empty wave |
| — | run ends (tent falls) | — | 36 is discarded with the run; nothing persists |

### Interactions with Other Systems

| System | Direction | What flows | Owner of the interface |
|--------|-----------|-----------|------------------------|
| **4 Game Data** | in | `data/endless_waves.json` shapes; endless curve constants | 4 loads; 36 reads |
| **11 Enemy Behaviour** | out | `hp_mul`, `dmg_mul`, `speed_mul` per wave, supplied at spawn | **36 computes; 11 applies** |
| **12 Waves** | both | 36 returns a composed wave; 12 schedules, spawns and clears it | 12 calls 36 only in an endless run |
| **35 Endless Mode Shell** | in | "this run is endless" | 35 sets; 36 never reads campaign `cycle` |
| **3 RNG** | in | seeded stream for shape selection | 36 draws; see the ADR-0003 note below |
| **37 Make Camp** | out | wave index, so the pause can fall every 2 waves | 37 reads 36's index |
| **39 Endless Enemy Variant** | in | one extra enemy type usable in shapes | 39 defines; 36 may reference it once it exists |
| **40 Wave Score & Record** | out | wave index as the score | 40 reads |

**RNG note.** `ADR-0003` is **Proposed**, and it names the `SPAWN` stream as
owning "enemy composition, wave rolls" — this system. 36 must draw shape
selection from a seeded stream, never global `randf()`, or the sweep is not
reproducible. Until ADR-0003 is Accepted, 36 takes an explicit seed argument
instead of depending on a global stream registry.

## Formulas

All four curve constants live in `data/endless_waves.json` under `curve`, so a
balance pass tunes them without a code change. No formula here reads
`hp_per_night`, `hp_per_cycle`, `dmg_per_night` or `dmg_per_cycle` from
`data/difficulty.json`.

### F1 — `hp_mul`

The `hp_mul` formula is defined as:

`hp_mul = 1 + (hp_ceil - 1) * (1 - 1 / (1 + (max(n, 1) - 1) / hp_half))`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| `n` | int | 1–unbounded | calculated (wave index) | Global endless wave index, 1-based |
| `hp_ceil` | float | 2.0–10.0 | data file | Asymptotic HP multiplier the curve approaches and never reaches |
| `hp_half` | float | 5.0–25.0 | data file | Wave at which the curve has covered half of its remaining headroom |

**Output Range:** 1.0 at wave 1, rising monotonically and decelerating toward
`hp_ceil`. With the shipped defaults: wave 5 = 2.43, wave 10 = 3.37, wave 20 =
4.28, wave 40 = 4.98, wave 100 = 5.54. It never reaches `hp_ceil`, so no wave is
ever exactly at the ceiling.

**Example:** `n = 10`, `hp_ceil = 6.0`, `hp_half = 10.0` →
`1 + 5 * (1 - 1/(1 + 9/10))` = `1 + 5 * (1 - 0.5263)` = **3.37**. A crawler
(base 30 HP) spawns with 101 HP.

**Boundary note:** `max(n, 1)` clamps the index. Without it, `n = 0` returns
0.818 — a multiplier *below* 1, which would make wave 0's enemies weaker than
base. Wave indices start at 1 so the case is unreachable in play, but the clamp
makes the formula total rather than relying on the caller's discipline.

### F2 — `count_scale`

The `count_scale` formula is defined as:

`count_scale = 1 + (count_ceil - 1) * (1 - 1 / (1 + (max(n, 1) - 1) / count_half))`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| `n` | int | 1–unbounded | calculated (wave index) | Global endless wave index, 1-based |
| `count_ceil` | float | 1.5–5.0 | data file | Asymptotic count multiplier |
| `count_half` | float | 5.0–30.0 | data file | Wave at which half the count headroom is covered |

**Output Range:** 1.0 at wave 1, decelerating toward `count_ceil`. With
defaults: wave 5 = 1.50, wave 10 = 1.86, wave 20 = 2.23, wave 40 = 2.53, wave 100
= 2.78.

**Example:** `n = 20`, `count_ceil = 3.0`, `count_half = 12.0` → `2.23`. A group
authored at 4 enemies becomes `roundi(4 * 2.23)` = **9** enemies. R4's
`max_count` cap applies after rounding, so a shape can bound its own worst case.

### F3 — `dmg_mul`

The `dmg_mul` formula is defined as:

`dmg_mul = 1 + (dmg_ceil - 1) * (1 - 1 / (1 + (max(n, 1) - 1) / dmg_half))`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| `n` | int | 1–unbounded | calculated (wave index) | Global endless wave index, 1-based |
| `dmg_ceil` | float | 1.5–5.0 | data file | Asymptotic damage multiplier |
| `dmg_half` | float | 5.0–30.0 | data file | Wave at which half the damage headroom is covered |

**Output Range:** 1.0 at wave 1, decelerating toward `dmg_ceil`. With defaults
(`dmg_ceil = 3.0`, `dmg_half = 15.0`) the curve sits **below** `hp_mul` at every
wave, so a wave the player can survive early stays survivable in principle as the
night deepens: enemies get tougher to kill, not more lethal per hit.

**Example:** `n = 20` → `1 + 2 * (1 - 1/(1 + 19/15))` = **2.12**. A crawler
(base 7 damage) hits for 15.

**Verified:** `dmg_mul < hp_mul` holds strictly for every wave from 2 to 100,000
at the shipped defaults. (At `n = 1` both equal exactly 1.0, so the two curves
touch at the origin but never cross.)

### F4 — `boss_interval`

The `boss_interval` rule is defined as:

`is_boss_wave = (n mod boss_interval == 0)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| `n` | int | 1–unbounded | calculated (wave index) | Global endless wave index, 1-based |
| `boss_interval` | int | 5–20 | data file | Waves between boss shapes |

**Output Range:** boolean. With `boss_interval = 10`, waves 10, 20, 30… are boss
waves. A boss wave still draws a shape from the banded pool (R3); the shape must
declare `boss: true`, and if no boss-capable shape exists in the band the wave
falls back per E3.

**Example:** `n = 30`, `boss_interval = 10` → `30 mod 10 == 0` → **true**.

**Note:** this replaces the campaign's `every: 5` night rule (`waves.gd:66`),
which has no meaning in a mode with no nights.

### F5 — `speed_mul`

The `speed_mul` formula is defined as:

`speed_mul = 1.0`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| — | — | — | constant | No inputs; endless does not scale enemy speed |

**Output Range:** exactly 1.0 at every wave. Enemies move at their base speed
for the whole run.

**Rationale:** `scripts/core/enemy.gd:59` records why the campaign caps speed at
1.25 — "a night-5 spider that moves faster than the dog cannot be kited". That
readability constraint matters more in endless, where the player has no day phase
to recover and no cycle reset. Speed is therefore **not** a difficulty lever in
this mode; pressure comes from shape, count and toughness. If a future balance
pass wants speed pressure, it must raise `speed_cap` in `data/difficulty.json`
deliberately and re-run the campaign suite, because that value is shared.

### Combined threat ceiling

`hp_mul` and `count_scale` multiply within a wave, so total threat is roughly
`count_scale * hp_mul`. At the shipped defaults the worst case is
**3.0 × 6.0 = 18×** a wave-1 equivalent — reached asymptotically, never at once.
This 18× is a **deliberate design ceiling**: raising `hp_ceil` and `count_ceil`
together reintroduces the arithmetic wall the bounded curve exists to prevent
(the campaign curve reaches 326× by night 40). Tune these two down, not up, and
let shape variety and system 39 carry late-run pressure.

### Feedback loops

- **Positive loop (intended, damped):** a deeper run unlocks harder shape bands,
  which makes the run harder, which ends it sooner. This is the mode's escalation
  working as designed; the ceiling on F1–F3 is the damper that keeps it fair.
- **No economy loop in this system.** 36 sets no price and pays no reward; cost
  curves belong to 38 and rewards to 12 and 17.

## Edge Cases

### From the rules (Section C)

- **E1 — If a band's eligible shapes are all excluded by the no-repeat rule
  (R3)**: relax the no-repeat constraint for that wave only, rather than
  returning nothing. A single repeat is better than an empty wave.
- **E2 — If `data/endless_waves.json` fails to load or is empty**: the run cannot
  start. Fail loudly at mode entry with a named error. Never silently fall back
  to campaign waves, which would make an endless run score campaign nights and
  corrupt the record.
- **E3 — If a wave's band has no shape at all** (authoring gap): fall back to the
  nearest band below, then the nearest above, then the first shape in the file.
  Never return an empty wave — an empty wave would end the night and hand the
  player a free clear.
- **E4 — If a boss wave (F4) finds no `boss: true` shape in its band**: draw a
  non-boss shape and log the gap. The boss cadence is skipped for that wave, not
  substituted with an arbitrary enemy.
- **E5 — If a shape names a gate index outside 0–3**: reject the shape at load
  time (data validation), not at spawn. A bad shape must never reach a live wave.
- **E6 — If a shape names zero gates**: reject at load, as E5. R6 forbids it.
- **E7 — If a shape references an enemy type absent from `data/enemies.json`**
  (or 39's variant before it exists): reject at load. This is how 39's absence
  stays safe — 36 may reference the type, and validation fails loudly until 39
  lands, rather than crashing mid-wave.

### From the formulas (Section D)

- **E8 — If `n <= 0`**: F1–F3 clamp via `max(n, 1)` and return 1.0, but `compose`
  rejects `n < 1` outright as a caller error. Wave 0 has no meaning and a
  silently-clamped wave 0 would score as wave 1.
- **E9 — If a curve constant sits outside its documented range** (for example
  `hp_ceil = 1.0` or a negative value): clamp to the documented minimum at load
  and log. `hp_ceil < 1` would make later waves *weaker* than wave 1 — a silent
  inversion of the entire difficulty curve, and the most damaging single
  misconfiguration available.
- **E10 — If `count_scale` rounding yields 0** for a group authored at 1 enemy:
  floor the scaled count at 1. A group that vanishes is an authoring bug, not a
  difficulty reduction.
- **E11 — If a shape's `max_count` (R4) is lower than its authored count**: reject
  the shape at load. Otherwise wave 1 — where `count_scale(1) = 1.0` — would
  exceed the shape's own declared cap.

### From the interfaces

- **E12 — If 11 Enemy Behaviour's multiplier argument is absent** (the campaign
  path): campaign scaling applies unchanged. This is the guard that keeps R8
  true, and it requires an explicit regression test.
- **E13 — If the seed is 0**: valid; a zero seed must behave like any other seed.
  The seeded stream must never be re-seeded mid-run, or R10 (pure function of
  `(wave_index, seed)`) breaks and the sweep stops being reproducible.
- **E14 — If 39's endless enemy is referenced by a shape after 39 is removed or
  renamed**: caught by E7 at load. No runtime path may spawn an undefined type.

### Known degenerate strategy

With `speed_mul = 1.0` (F5) and a saturating curve, a fully-built late camp could
in principle stall indefinitely: the curve stops growing, so if the player's
defence out-scales it, waves stop being threatening. **This is the real cost of
choosing a bounded curve, and this GDD does not claim to solve it.** The intended
answer is shape variety (R3's bands) plus system 39's endless-only enemy — that
is, escalation by new problems rather than by numbers, per endless Pillar 4. The
sweep required by the Acceptance Criteria must demonstrate that a strong camp
still meets rising pressure; if it does not, the fix belongs in 39's scope or in
the band table, not in raising `hp_ceil`.

## Dependencies

### Upstream — this system depends on

| # | System | Hard / Soft | Data interface | GDD status |
|---|--------|-------------|----------------|------------|
| 4 | Game Data | **Hard** | Loads `data/endless_waves.json`: the shape table, the `curve` constants and `boss_interval`. 36 reads; it never writes data files. | No GDD |
| 11 | Enemy Behaviour | **Hard** | 36 supplies `hp_mul`, `dmg_mul`, `speed_mul` at spawn; 11 applies them to base stats from `data/enemies.json`. 11's `Enemy._init` gains an **optional** multiplier argument (decided 2026-12-06). | No GDD |
| 12 | Waves | **Hard** | 36 exposes `compose(wave_index, seed) -> wave`. 12 calls it only in an endless run, and owns the runtime state machine (intermission, spawning, waiting, cleared) and the spawn cadence. | No GDD |
| 35 | Endless Mode Shell | **Hard** | 35 establishes that the run is endless and therefore that 12 routes to 36. 36 never reads campaign `cycle`. | No GDD |
| 3 | RNG | **Hard** | A seeded stream for shape selection (R3). 36 takes an explicit seed argument until ADR-0003 is Accepted. | No GDD |
| 39 | Endless Enemy Variant | **Soft** | One extra enemy type that shapes may reference. 36 works without it; E7 rejects a shape that names it before 39 exists. | No GDD |

### Downstream — these depend on this system

| # | System | Hard / Soft | What it consumes | GDD status |
|---|--------|-------------|------------------|------------|
| 37 | Make Camp | **Hard** | The global wave index, so the paid pause can fall every 2 waves. | No GDD |
| 38 | Endless Cost Curves | **Soft** | The wave index, as the input to its rising dawn and tower prices. | No GDD |
| 39 | Endless Enemy Variant | **Soft** | The shape table, which must be able to name its type. | No GDD |
| 40 | Wave Score & Record | **Hard** | The wave index as the run's score, and the wave count for `best_wave`. | No GDD |
| 34 | Balance Harness | **Hard** | `compose(n, seed)` as a pure function it can sweep without a `Game` instance — the property R10 exists to guarantee. | No GDD |

### Bidirectional consistency

`systems-index.md` row 36 records `Depends On: 4, 11, 12, 35`, which matches the
hard upstream set above; 3 RNG and 39 are recorded here as additional edges and
should be added to that row. `systems-index.md` records 37, 38, 39 and 40 as
depending on 36, which matches the downstream set above; **34 Balance Harness
is not listed as a dependent there** and should be added, because the endless
sweep is a hard consumer of R10.

### Undesigned dependencies — provisional assumptions

**Every dependency of this system is undesigned.** No upstream GDD exists, so
the interfaces above are this GDD's *proposal*, not an agreed contract. Two are
load-bearing and must be settled before implementation:

- **11 Enemy Behaviour's optional multiplier argument.** R5 and E12 depend on it.
  If 11's owner prefers a different shape, F1–F3's delivery mechanism changes
  while their maths does not.
- **12 Waves' endless routing.** R8 requires that the campaign path stay
  byte-identical. Whether 12 branches internally or 35 intercepts the call is an
  architecture decision for `/create-architecture`, not this GDD.

## Visual/Audio Requirements

**This system owns no art and no audio.** It emits data; 12 Waves, 21 World
Renderer, 25 Particles and 26 Audio render and sound it, exactly as they do for
campaign waves.

Two inherited behaviours must hold:

- **The wave banner** is drawn by the existing banner path. R9 constrains its
  content — wave number and authored flavour line only, never a count or a
  composition.
- **Each authored shape carries a flavour line**, in the campaign's established
  tone, so a wave reads as a deliberate problem rather than a random roll. This
  is a data requirement on `data/endless_waves.json`, not an art task.

## Game Feel

**The feel is legibility, not spectacle.** Endless Pillar 5 requires that when
the tent falls, the player can name which wave and what broke. Three properties
serve it:

- **A wave is one authored problem, not a random roll.** Because shapes are
  authored (R1), each wave has an identity a player can learn and name —
  "the armoured lead again", not "wave 14 happened".
- **Speed never changes (F5).** Enemy movement stays at base speed for the whole
  run, so a spider that could be kited on wave 1 can still be kited on wave 100.
  The player's skill does not expire.
- **The difficulty ramp is felt as variety, not as a numbers wall.** The
  saturating curve means a wave 40 enemy is tougher but not unrecognisable; what
  changes is which shapes are in the pool.

The mode's tension comes from the pause rhythm and the permanent losses owned by
35 and 37, not from this system. 36's job is to make each wave a fair, nameable
problem.

## UI Requirements

**This system draws nothing.** It exposes the global wave index; 23 HUD and 40
Wave Score & Record own every pixel.

Two requirements on its consumers:

- **The wave counter is the mode's score** and, per the endless concept's Visual
  Identity Anchor, must be the brightest UI element at night. 36 supplies the
  index; 23 and 40 decide how it is shown. This GDD does not specify the HUD.
- **No enemy count reaches the player (R9).** A UI that wants to show
  composition must not; 36 deliberately does not expose a composition summary to
  any UI-facing call.

## Cross-References

[To be designed]

## Acceptance Criteria

Every criterion is independently verifiable by a QA tester without reading this
GDD. Criteria AC1–AC10 cover the core rules (Section C); AC11–AC16 cover the
formulas (Section D); AC17–AC22 cover the edge cases (Section E).

### Core rules

- **AC1 — GIVEN** an endless run at wave index `n`, **WHEN** `compose(n, seed)`
  is called twice with the same arguments, **THEN** both calls return identical
  waves — same shape, same group counts, same gates, same multipliers. (R10)
- **AC2 — GIVEN** a run in progress, **WHEN** waves are composed for indices
  1, 2, 3 … 1000, **THEN** every call returns a non-empty wave and no index is
  refused. (R2)
- **AC3 — GIVEN** a shape with `min_wave = 5` and `max_wave = 9`, **WHEN** waves
  1–4 and 10+ are composed, **THEN** that shape is never selected. (R3)
- **AC4 — GIVEN** two consecutive waves `n` and `n+1` composed from the same
  seed, **WHEN** both bands contain more than one eligible shape, **THEN** the
  two waves use different shapes. (R3)
- **AC5 — GIVEN** a shape authored with 4 enemies in a group and
  `count_scale(n) = 2.23`, **WHEN** the wave is composed, **THEN** that group
  contains `roundi(4 * 2.23)` = 9 enemies, or fewer if `max_count` is lower.
  (R4)
- **AC6 — GIVEN** an endless wave, **WHEN** its enemies are spawned, **THEN**
  each spawn receives `hp_mul`, `dmg_mul` and `speed_mul` as explicit
  multipliers, and no spawn reads `hp_per_night` or `hp_per_cycle`. (R5)
- **AC7 — GIVEN** a shape naming gates `[0, 2]`, **WHEN** the wave is composed,
  **THEN** only gates 0 and 2 are used, and gate indices are always within
  0–3. (R6)
- **AC8 — GIVEN** `boss_interval = 10`, **WHEN** waves 1–30 are composed, **THEN**
  exactly waves 10, 20 and 30 are boss waves, and no other wave is. (R7)
- **AC9 — GIVEN** the campaign test suite, **WHEN** it is run after 36 is added,
  **THEN** every campaign wave assertion still passes and `data/waves.json` and
  `WaveRunner.build_waves(n, cycle)` are byte-identical to their pre-36 state.
  (R8)
- **AC10 — GIVEN** any endless wave, **WHEN** its banner is shown, **THEN** the
  banner displays the wave number and the shape's flavour line, and never an
  enemy count or a composition. (R9)

### Formulas

- **AC11 — GIVEN** `hp_ceil = 6.0` and `hp_half = 10.0`, **WHEN** `hp_mul` is
  evaluated at waves 5, 10, 20, 40 and 100, **THEN** the results are 2.43, 3.37,
  4.28, 4.98 and 5.54 (±0.01). (F1)
- **AC12 — GIVEN** any wave index from 1 to 100,000, **WHEN** `hp_mul` is
  evaluated, **THEN** the result is ≥ 1.0, is monotonically non-decreasing, and
  is strictly less than `hp_ceil`. (F1)
- **AC13 — GIVEN** `count_ceil = 3.0` and `count_half = 12.0`, **WHEN**
  `count_scale` is evaluated at waves 5, 10, 20, 40 and 100, **THEN** the
  results are 1.50, 1.86, 2.23, 2.53 and 2.78 (±0.01). (F2)
- **AC14 — GIVEN** `dmg_ceil = 3.0` and `dmg_half = 15.0`, **WHEN** `dmg_mul` and
  `hp_mul` are evaluated at every wave from 2 to 100,000, **THEN** `dmg_mul` is
  strictly less than `hp_mul` at every one of them. (F3)
- **AC15 — GIVEN** `boss_interval = 10`, **WHEN** the boss rule is evaluated at
  `n = 30`, **THEN** it returns true, and at `n = 29` it returns false. (F4)
- **AC16 — GIVEN** any wave index, **WHEN** `speed_mul` is evaluated, **THEN** it
  returns exactly 1.0, and no endless enemy moves faster than its base speed.
  (F5)

### Edge cases

- **AC17 — GIVEN** a band whose only eligible shape was used at wave `n-1`,
  **WHEN** wave `n` is composed, **THEN** that shape is repeated rather than an
  empty wave being returned. (E1)
- **AC18 — GIVEN** `data/endless_waves.json` is missing, empty or malformed,
  **WHEN** the player enters endless mode, **THEN** the mode refuses to start
  with a named error, and no campaign wave is ever substituted. (E2)
- **AC19 — GIVEN** a wave whose band contains no shape at all, **WHEN** it is
  composed, **THEN** a shape from the nearest band below is used, and the wave
  is non-empty. (E3)
- **AC20 — GIVEN** a shape naming gate index 4, a shape naming zero gates, or a
  shape naming an enemy type absent from `data/enemies.json`, **WHEN** the data
  loads, **THEN** that shape is rejected at load with a named error, and no live
  wave ever uses it. (E5, E6, E7)
- **AC21 — GIVEN** `hp_ceil` is set to 1.0 or a negative value, **WHEN** the
  data loads, **THEN** the value is clamped to the documented minimum and a
  warning is logged, and no later wave is weaker than wave 1. (E9)
- **AC22 — GIVEN** a campaign run, **WHEN** enemies spawn without 36's
  multiplier argument, **THEN** campaign scaling is applied exactly as before
  36 existed. (E12)

### Sweep criteria (system 34's endless pass)

These require the endless sweep, which does not exist yet. They are recorded
here so the mode's central risk has an owner and a test, not as a claim that it
currently passes.

- **AC23 — GIVEN** the endless sweep harness, **WHEN** waves 1–20 are simulated
  under the active and passive policies, **THEN** no wave is trivially clearable
  (a dead stretch) and no wave is impossible. This is the endless concept's MVP
  requirement.
- **AC24 — GIVEN** a strong late-run camp, **WHEN** the sweep simulates past wave
  40, **THEN** rising pressure is still observed — the degenerate stall named in
  Section E does not occur. **If it does, the fix belongs in 39 or the band
  table, not in raising `hp_ceil`.**

## Open Questions

[To be designed]
