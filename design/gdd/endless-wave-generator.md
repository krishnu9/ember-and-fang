# Endless Wave Generator

> Authoring guidance: .claude/docs/templates/guidance/game-design-document-guide.md (load per-section as you author — do not read entirely).

> **Status**: Approved by the user, 2026-12-23
> **Author**: Krishnu Pradhan + Claude Code
> **Last Updated**: 2026-12-23 (curve re-based, shapes authored, enemy scaling corrected); 2026-12-24 (Widow every 10 waves)
> **Last Verified**: 2026-12-24, by sweep; see `production/qa/balance-long-night.md`
> **Implements Pillar**: Endless Pillar 4 (Escalation by new problems); supports Pillar 1 (The night never resets)

## Summary

The generator builds every wave of a Long Night from **authored shapes** and
scales them with its **own difficulty curve**. Early pressure comes from new
shapes unlocking. From wave 10 spider HP also climbs steadily, so that every run
ends. It is a pure function of
`(wave_index, seed)`, so it can be tested and swept. Campaign waves are untouched.

**What changed from the 2026-12-06 draft**

| Draft | Now | Why |
|---|---|---|
| Campaign HP reaches 17× at night 20, 326× at night 40 | 7.4× and 49× | The draft missed that the night number resets every cycle |
| `hp_ceil` 6, `hp_half` 10 | 4 and 24, plus a late rise | The draft hit 3.2× HP by wave 9, where the campaign is at 1.35× |
| HP capped forever | Climbs steadily from wave 10 | A strong camp could have stalled forever |
| Camp every 2 waves | Every 5 | First playtest: short watches felt interrupted |
| Multipliers passed as an argument | Read from `game.enemy_scale` | Summons and splitter children would have been missed |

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
- **The campaign curve is tied to nights and cycles.** `enemy.gd` scales by the
  night within a cycle, times `1.6` per cycle. It jumps at each cycle and assumes
  a day of gathering before every night, which this mode does not have.

The generator composes each wave from **authored shapes**, deliberate problems
such as "armoured lead, fast tail, one road", and applies a smooth curve. New shapes
keep arriving until wave 30; a steady HP rise from wave 10 ends the run.

Without this system the mode has no content past the campaign's five nights and
no way to be scored: system 40 counts waves, and there would be nothing to count
beyond a repeating trio.

## Detailed Design

### Core Rules

**R1 — A wave is an authored shape plus the curve.** Every endless wave is one
shape from `data/endless.json`, with its group counts and enemy stats
scaled by the curve in Formulas. A shape names its own problem: which
gates open, which enemy types lead, and how they interleave. The generator never
invents a shape at runtime.

**R2 — The wave index is global and unbounded.** Endless waves are numbered 1, 2,
3… for the whole run, with no night boundary and no cycle rollover. There is no
cap and no "final wave". It is the wave being fought; the score is waves cleared
(`endless-run-rules.md` R15).

**R3 — Shapes are drawn from a banded pool, seeded and without immediate
repeat.** Each shape declares a `min_wave` and `max_wave` band. Wave *n* draws
from shapes whose band contains *n*, using a seeded stream, and may not repeat
the shape used at wave *n-1*. Boss shapes are drawn only on boss waves, and boss
waves draw only boss shapes. Bands are how the mode escalates by new problems:
early waves can only draw simple shapes, later waves unlock harder ones.

**R4 — Counts scale with a bounded curve, never past it.** Each group's count
is `shape_count * count_scale(n)`, where `count_scale` decelerates toward a
ceiling (F2). No shape may exceed its own declared `max_count`.

**R5 — Enemy stats come from the endless curve.** Before each wave the generator's
`hp_mul`, `dmg_mul` and `speed_mul` are placed in `game.enemy_scale`, and every
spider created reads them, including Widow summons and splitter children. **It
never uses `hp_per_night` or `hp_per_cycle`.** See ADR-0005.

**R6 — Gates are named per shape, from the four that exist.** A shape lists its
gates as indices into the world's four gates (north, south, west, east, lanes
0–3 per `scripts/core/world_layout.gd`). A shape may not name a gate that does
not exist, and may not name zero gates.

**R7 — The boss arrives every tenth wave, not `every: 5`.** A shape
declares `boss: true`; the generator schedules a boss shape at a fixed wave
interval (F4). The campaign's `every: 5` night rule does not apply, because
endless has no nights.

**R8 — The campaign wave path is untouched.** `WaveRunner.build_waves(n, cycle)`
and `data/waves.json` stay byte-identical. Endless composition is a separate
entry point that 12 calls only when the run is endless.

**R9 — No enemy is ever counted to the player.** Wave banners show the wave
number and the shape's authored flavour line only, never a composition or a
count. This carries forward the shipped v1.4 rule.

**R10 — Composition is a pure function of `(wave_index, seed)`.** Same inputs, same
wave. To honour R3's no-repeat rule, the choice for wave *n* is found by replaying
the seeded choices from wave 1, not by remembering the last one.

**R11 — Crowds are limited.** Gate spawns wait while 40 spiders are alive. Widow
summons are skipped at 50. Splitter children always appear. Nothing owed by a
gate is dropped.

### The shapes

Counts are at `count_scale` 1. Each group's `max_count` is twice its count,
except the Widow's, which is always 1.
Spiders leave the gates 0.8 s apart, as a shared default a shape may
override (campaign waves use 0.70 to 0.85). In data, a carapace is `armored` and
the Widow is `boss`. All spiders exist today. Lines are placeholders for you to rewrite.

| Shape | Waves | Gates | Spiders | Banner line |
|---|---|---|---|---|
| First feelers | 1–6 | N, W | 4 crawlers | SOMETHING STIRS IN THE TREELINE |
| Both hands | 1–9 | S, E | 5 crawlers | THE CANOPY CLOSES IN |
| Quick feet | 3–14 | N, E | 3 runners, 3 crawlers | LIGHT FEET ON DRY LEAVES |
| Iron lead | 5–20 | W | 1 carapace, 3 runners | SOMETHING HEAVY COMES FIRST |
| One road | 6+ | S | 8 crawlers, 2 runners | THEY HAVE CHOSEN A PATH |
| Spit line | 8+ | N, S | 3 spitters, 4 crawlers | THE LEAVES HISS |
| Broken brood | 10+ | W, E | 3 splitters, 3 crawlers | CUT ONE AND COUNT AGAIN |
| Shell wall | 13+ | N | 4 carapaces, 2 spitters | THE GROUND KNOCKS BACK |
| Four doors | 16+ | all | 6 crawlers, 4 runners, 1 carapace | EVERY PATH AT ONCE |
| Rolling brood | 20+ | N, W | 4 splitters, 5 runners | THE DARK COMES APART |
| Siege | 25+ | E | 3 carapaces, 4 spitters | THEY ARE IN NO HURRY |
| The whole wood | 30+ | all | 5 crawlers, 3 runners, 2 carapaces, 2 spitters, 2 splitters | THE TREES ARE EMPTY NOW |
| *Widow walks* (boss) | 10–29 | all | Widow, 4 crawlers | SHE COMES DOWN FROM THE BRANCHES |
| *Widow's court* (boss) | 30+ | all | Widow, 2 spitters, 2 splitters | SHE DID NOT COME ALONE |

Single-gate shapes stress one side of the camp, which is what punishes a player
who built only one strong side.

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
| **4 Game Data** | in | `data/endless.json` shapes; endless curve constants | 4 loads; 36 reads |
| **11 Enemy Behaviour** | out | `hp_mul`, `dmg_mul`, `speed_mul` per wave, through `game.enemy_scale` | **36 computes; 11 applies** |
| **12 Waves** | both | 36 returns a composed wave; 12 schedules, spawns and clears it | 12 calls 36 only in an endless run |
| **35 Endless Mode Shell** | in | "this run is endless" | 35 sets; 36 never reads campaign `cycle` |
| **3 RNG** | in | seeded stream for shape selection | 36 draws; see the ADR-0003 note below |
| **37 Make Camp** | out | wave index, so the pause can fall every 5 waves | 37 reads 36's index |
| **40 Wave Score & Record** | out | wave index; the score is waves cleared | 40 reads |

**RNG note.** `ADR-0003` is **Proposed**, and it names the `SPAWN` stream as
owning "enemy composition, wave rolls" — this system. 36 must draw shape
selection from a seeded stream, never global `randf()`, or the sweep is not
reproducible. Until ADR-0003 is Accepted, 36 takes an explicit seed argument
instead of depending on a global stream registry.

## Formulas

All constants live in `data/endless.json` under `curve`. These defaults are
starting values chosen to sit near the campaign's difficulty at the same number
of waves; the sweep will change them.

### F1 — `hp_mul`

`hp_mul = 1 + (hp_ceil - 1) * (n - 1) / (hp_half + n - 1) + tail_rate * max(0, n - tail_start)`

| Variable | Type | Range | Default | Description |
|---|---|---|---|---|
| `n` | int | 1 and up | n/a | Wave index |
| `hp_ceil` | float | 2.0–6.0 | 4.0 | What the first part approaches |
| `hp_half` | float | 10–40 | 24 | Waves past the first to reach half of that |
| `tail_start` | int | 5–60 | 10 | Last wave before the steady rise |
| `tail_rate` | float | 0.02–0.50 | 0.2 | HP multiplier added per wave after it |

**Example:** wave 20: `1 + 3 * 19/43 + 0.2 * 10` = **4.33**. A crawler (30 HP) has 130.

Tuned 2026-12-24; see `production/qa/balance-long-night.md`.

HP is the only stat that rises forever. Uncapped damage would kill in one
unreadable hit, speed would outrun the dog, and count would fill the screen.

### F1b — `boss_hp`

`boss_hp = boss_first + boss_step * (visit - 1)`, and the Widow's HP is
`460 * hp_mul * boss_hp`. `visit` counts her appearances: 1 at wave 10, 2 at wave 20.

`boss_first` 0.2–1.5, default **0.35**. `boss_step` 0–0.5, default **0.15**.

**Example:** wave 10: `460 * 1.82 * 0.35` = **293 HP**. Without this she had 837 and
ended every simulated run on her first visit, as she did the user's.

### F2 — `count_scale`

`count_scale = 1 + (count_ceil - 1) * (n - 1) / (count_half + n - 1)`

`count_ceil` 1.5–3.0, default **2.0**. `count_half` 10–40, default **20**.

**Example:** wave 20 = 1.49, so a group of 4 becomes `roundi(5.95)` = **6**.

### F3 — `dmg_mul`

`dmg_mul = 1 + (dmg_ceil - 1) * (n - 1) / (dmg_half + n - 1)`

`dmg_ceil` 1.5–3.0, default **2.0**. `dmg_half` 15–50, default **30**.

**Example:** wave 20 = 1.39, so a crawler (7 damage) hits for 9.7.

### Values at the defaults

| Wave | `hp_mul` | `count_scale` | `dmg_mul` | Campaign HP at the same wave count |
|---:|---:|---:|---:|---:|
| 1 | 1.00 | 1.00 | 1.00 | 1.00 |
| 5 | 1.43 | 1.17 | 1.12 | 1.16 |
| 9 | 1.75 | 1.29 | 1.21 | 1.35 |
| 20 | 4.33 | 1.49 | 1.39 | 1.86 |
| 36 | 7.98 | 1.64 | 1.54 | 2.97 |
| 45 | 9.94 | 1.69 | 1.59 | 4.64 |
| 60 | 13.13 | 1.75 | 1.66 | 7.42 |
| 100 | 21.41 | 1.83 | 1.77 | 26.19 |

### F4 — `boss_interval`

The `boss_interval` rule is defined as:

`is_boss_wave = (n mod boss_interval == 0)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| `n` | int | 1–unbounded | calculated (wave index) | Global endless wave index, 1-based |
| `boss_interval` | int | multiples of `waves_per_watch`, up to 20 | data file, default 10 | Waves between boss shapes |

**Output Range:** boolean. With `boss_interval = 10`, waves 10, 20, 30… are boss
waves. A boss wave still draws a shape from the banded pool (R3); the shape must
declare `boss: true`, and if no boss-capable shape exists in the band the wave
falls back per E3.

**Example:** `n = 30`, `boss_interval = 10` → `30 mod 10 == 0` → **true**.

**Note:** this replaces the campaign's `every: 5` night rule (`waves.gd:62`),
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

**Rationale:** `scripts/core/enemy.gd:61` records why the campaign caps speed at
1.25 — "a night-5 spider that moves faster than the dog cannot be kited". That
readability constraint matters more in endless, where the player has no day phase
to recover and no cycle reset. Speed is therefore **not** a difficulty lever in
this mode; pressure comes from shape, count and toughness. Raising
`speed_cap` would have no effect here, since endless does not read it.

### Feedback loops

- A deeper run unlocks harder shapes, which ends it sooner. Intended.
- Income is capped (`endless-run-rules.md` F1) while HP keeps rising, so a camp
  that stops growing is eventually overrun. Intended; this is how runs end.

## Edge Cases

### From the rules (Section C)

- **E1 — If a band's eligible shapes are all excluded by the no-repeat rule
  (R3)**: relax the no-repeat constraint for that wave only, rather than
  returning nothing. A single repeat is better than an empty wave.
- **E2 — If `data/endless.json` fails to load or is empty**: the run cannot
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
- **E7 — If a shape references an enemy type absent from `data/enemies.json`**:
  reject at load.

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

- **E12 — If `game.enemy_scale` is empty** (the campaign): campaign scaling applies
  exactly as today. Needs a regression test.
- **E13 — If the seed is 0**: valid; a zero seed must behave like any other seed.
  The seeded stream must never be re-seeded mid-run, or R10 (pure function of
  `(wave_index, seed)`) breaks and the sweep stops being reproducible.

### Known degenerate strategy

A maxed camp could outlast a capped curve forever. `tail_rate` removes the cap, so
the question becomes how long such a camp lasts. AC24 checks it.

## Dependencies

### Upstream — this system depends on

| # | System | Hard / Soft | Data interface | GDD status |
|---|--------|-------------|----------------|------------|
| 4 | Game Data | **Hard** | Loads `data/endless.json`: the shape table, the `curve` constants and `boss_interval`. 36 reads; it never writes data files. | No GDD |
| 11 | Enemy Behaviour | **Hard** | Reads `game.enemy_scale` when set (ADR-0005). | No GDD |
| 12 | Waves | **Hard** | 36 exposes `compose(wave_index, seed) -> wave`. 12 calls it only in an endless run, and owns the runtime state machine (intermission, spawning, waiting, cleared) and the spawn cadence. | No GDD |
| 35 | Endless Mode Shell | **Hard** | 35 establishes that the run is endless and therefore that 12 routes to 36. 36 never reads campaign `cycle`. | No GDD |
| 3 | RNG | **Hard** | A seeded stream for shape selection (R3). 36 takes an explicit seed argument until ADR-0003 is Accepted. | No GDD |

### Downstream — these depend on this system

| # | System | Hard / Soft | What it consumes | GDD status |
|---|--------|-------------|------------------|------------|
| 37 | Make Camp | **Hard** | The global wave index, so camp can fall every 5 waves. | No GDD |
| 40 | Wave Score & Record | **Hard** | The wave index, from which it derives waves cleared and `best_wave`. | No GDD |
| 34 | Balance Harness | **Hard** | `compose(n, seed)` as a pure function it can sweep without a `Game` instance — the property R10 exists to guarantee. | No GDD |

### Index updates needed

`systems-index.md` should add 3 and drop 38 and 39 as dependents of 36, and list
34 as one. It is not edited here because the main checkout has uncommitted
changes to it.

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
  is a data requirement on `data/endless.json`, not an art task.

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
- **The ramp is felt as variety first.** New shapes keep appearing until
  wave 30, while spiders grow steadily tougher from wave 10.

The mode's tension comes from the pause rhythm and the permanent losses owned by
35 and 37, not from this system. 36's job is to make each wave a fair, nameable
problem.

## UI Requirements

**This system draws nothing.** It exposes the global wave index; 23 HUD and 40
Wave Score & Record own every pixel.

Two requirements on its consumers:

- **The wave counter is the mode's headline** and, per the endless concept's Visual
  Identity Anchor, must be the largest number on the HUD. 36 supplies the
  index; 23 and 40 decide how it is shown. This GDD does not specify the HUD.
- **No enemy count reaches the player (R9).** A UI that wants to show
  composition must not; 36 deliberately does not expose a composition summary to
  any UI-facing call.

## Tuning Knobs

| Knob | Affects | Turn it when |
|---|---|---|
| Shape wave ranges | When new problems appear | A stretch feels the same |
| `hp_half` | Difficulty of the first 20 waves | Too few runs reach camp 1, or all do easily |
| `tail_rate` | How long strong runs last | Runs reach wave 100, or all end at once |
| `boss_first`, `boss_step` | How hard each Widow visit is | Runs pile up on waves 10 or 20 |
| `count_ceil` | Crowding | The browser slows, or waves feel empty |
| Spawn interval (0.8 s, safe 0.5–1.2) | How bunched a wave arrives | Waves trickle, or land all at once |
| `boss_interval` | How often the Widow comes | She feels routine |

## Cross-References

`endless-run-rules.md` (camp, income, score), ADR-0005 (code seam),
`production/epics/the-long-night/EPIC.md` (sweep targets).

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
- **AC5 — GIVEN** a shape authored with 4 enemies in a group, **WHEN** wave 20 is
  composed at the defaults, **THEN** that group contains 6 enemies, or fewer if
  `max_count` is lower.
  (R4)
- **AC6 — GIVEN** an endless wave, **WHEN** its enemies are spawned, **THEN**
  every spider, including summons and splitter children, uses that wave's
  multipliers, and none reads `hp_per_night` or `hp_per_cycle`. (R5)
- **AC7 — GIVEN** a shape naming gates `[0, 2]`, **WHEN** the wave is composed,
  **THEN** only gates 0 and 2 are used, and gate indices are always within
  0–3. (R6)
- **AC8 — GIVEN** `boss_interval = 10`, **WHEN** waves 1–30 are composed, **THEN**
  exactly waves 10, 20 and 30 are boss waves. (R7)
- **AC9 — GIVEN** the campaign test suite, **WHEN** it is run after 36 is added,
  **THEN** every campaign wave assertion still passes and `data/waves.json` and
  `WaveRunner.build_waves(n, cycle)` are byte-identical to their pre-36 state.
  (R8)
- **AC10 — GIVEN** any endless wave, **WHEN** its banner is shown, **THEN** the
  banner displays the wave number and the shape's flavour line, and never an
  enemy count or a composition. (R9)

### Formulas

- **AC11 — GIVEN** the default constants, **WHEN** F1, F2 and F3 are evaluated,
  **THEN** every value in the table above matches to ±0.01.
- **AC12 — GIVEN** any wave from 1 to 100,000, **WHEN** `hp_mul` is evaluated,
  **THEN** it is at least 1.0 and strictly greater than at the wave before. (F1)
- **AC13 — GIVEN** any wave, **THEN** `count_scale < count_ceil` and
  `dmg_mul < dmg_ceil`. (F2, F3)
- **AC14 — GIVEN** waves 2 to 100,000, **THEN** `dmg_mul < hp_mul`. (F3)
- **AC15 — GIVEN** 40 living spiders, **WHEN** a gate spawn is due, **THEN** it
  waits, and appears once the count drops. (R11)
- **AC16 — GIVEN** any wave index, **WHEN** `speed_mul` is evaluated, **THEN** it
  returns exactly 1.0, and no endless enemy moves faster than its base speed.
  (F5)

### Edge cases

- **AC17 — GIVEN** a band whose only eligible shape was used at wave `n-1`,
  **WHEN** wave `n` is composed, **THEN** that shape is repeated rather than an
  empty wave being returned. (E1)
- **AC18 — GIVEN** `data/endless.json` is missing, empty or malformed,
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
- **AC22 — GIVEN** a campaign run, **WHEN** enemies spawn with
  `game.enemy_scale` empty, **THEN** campaign scaling is applied exactly as before
  36 existed. (E12)

### Sweep criteria (system 34's endless pass)

These require the endless sweep, which does not exist yet. They are recorded
here so the mode's central risk has an owner and a test, not as a claim that it
currently passes.

- **AC23 — GIVEN** 25 seeds, **WHEN** the active player is simulated, **THEN** at
  least 90% reach the first camp and at least half of all runs end between waves 18 and 36.
- **AC24 — GIVEN** the same runs, **THEN** none reaches wave 100.

## Open Questions

- Are 14 shapes enough? The playtest decides; adding one is a data change.
- Do the starting values land near the sweep targets? Unknown until it runs.
