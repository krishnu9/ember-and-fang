# ADR-0003: Seeded RNG Streams

## Status

Proposed

> **Who may move this to `Accepted`: the user, or `technical-director` on the
> user's explicit confirmation.**

## Date

2026-11-11

## Last Verified

2026-11-11

## Revision

2026-11-11 — first version.

## Decision Makers

User (project owner). Claude Code (drafting). `/architecture-review` has not run
on this document. **No engine-specialist review has run, and no receipt records
one.** The Engine Compatibility section is a reference-document audit.

## Summary

Every state-affecting random value in the game comes from the global GDScript
stream, which Godot seeds from the system clock. The project already ships a
deterministic generator, `Rng32`, and does not use it for gameplay. This ADR
replaces all 52 global call sites with five named `Rng32` streams derived from
one master seed, and bans the global stream from `scripts/core/` and
`scripts/autoload/`.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (`4.7.stable`, probed 2026-11-11) |
| **Domain** | Foundation — determinism |
| **Layer** | Foundation |
| **Knowledge Risk** | LOW — no engine API is added. The decision removes global calls. |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `modules/`, `breaking-changes.md` |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | Confirm that `Rng32` produces identical output on 4.7 as on the JavaScript build it ports. The unit test in the Migration Plan is that check. |

`NOT SOURCEABLE — global-stream seeding behaviour on 4.7`. It is not covered by
`docs/engine-reference/godot/`. This ADR does not depend on it: it removes the
global stream rather than seeding it.

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None. |
| **Enables** | ADR — save slice registry: five `state` ints join the save. |
| **Blocks** | System 34 balance harness. Every determinism test. Screenshot comparison in `production/qa/evidence/`. |
| **Ordering Note** | Foundation layer. This decision is a prerequisite for any test that compares two runs. |

## Context

### Problem Statement

`architecture.md:604–609` states the contract: "a run with a fixed seed and a
fixed input script produces the same state hash". It also records that the
contract fails today. There is no `seed(` call in the repository, and Godot
seeds the global stream at startup. Two runs of the same build therefore diverge
on the first random draw, and no test can compare them.

### Current State

Measured 2026-11-11: **52 global call sites across 9 files**.

| File | Sites | State-affecting examples |
|---|---|---|
| `scripts/core/particles.gd` | 13 | none — draw placement |
| `scripts/core/game.gd` | 13 | wave composition, pickup spawn |
| `scripts/core/enemies.gd` | 13 | `:448` loot group, `:405` fang-mark chance |
| `scripts/autoload/audio.gd` | 5 | none — variation only |
| `scripts/main.gd` | 2 | world decoration |
| `scripts/core/fang_marks.gd` | 2 | mark placement |
| `scripts/core/enemy.gd` | 2 | behaviour rolls |
| `scripts/core/towers.gd` | 1 | `:249` fire chance |
| `scripts/core/dog.gd` | 1 | `:206` critical hit, `randf() < 0.14` |

`scripts/autoload/rng.gd` already holds `Rng32`, an exact mulberry32 port. It is
constructed for procedural decoration and sprite variants only.

### Constraints

- GDScript only.
- The visual output must not change. A seeded stream replaces a global stream;
  it does not change the distribution.
- The bug is live in shipped builds v1.1–v1.5. A fix must not change save data
  shape beyond five integers.
- Tests must remain deterministic without a viewport.

### Requirements

- `TR-03-001`: a run with a fixed seed and a fixed input script reproduces its
  state hash.
- No state-affecting random value may reach the save as a global-stream draw.
- Adding a cosmetic draw must not shift a gameplay result.
- The ban must be checkable by a script, not only by review.

## Decision

### Five named streams

One master seed, five streams. Each stream is an `Rng32` whose initial state is
the master seed mixed with a fixed 32-bit constant.

```gdscript
class_name RngStreams
extends RefCounted

## Fixed mixers. Never renumber: a changed constant reseeds every later run.
const SPAWN    := 0x53504157  # "SPAW"  enemy composition, wave rolls, pickup spawn
const COMBAT   := 0x434D4254  # "CMBT"  crits, damage jitter, tower fire
const LOOT     := 0x4C4F4F54  # "LOOT"  drop tables, fang-mark chances
const WORLD    := 0x574F524C  # "WORL"  decoration, critter variants
const COSMETIC := 0x434F534D  # "COSM"  particles, audio variation, mark placement

var spawn: Rng32
var combat: Rng32
var loot: Rng32
var world: Rng32
var cosmetic: Rng32

func _init(master_seed: int) -> void:
    spawn    = Rng32.new(master_seed ^ SPAWN)
    combat   = Rng32.new(master_seed ^ COMBAT)
    loot     = Rng32.new(master_seed ^ LOOT)
    world    = Rng32.new(master_seed ^ WORLD)
    cosmetic = Rng32.new(master_seed ^ COSMETIC)
```

### Why five streams and not one

A single stream makes every draw depend on every earlier draw. Adding one
particle then shifts the crit that follows it, and a cosmetic change becomes a
balance change. Five streams separate the concerns that answer different
questions: *what spawns*, *who wins a fight*, *what drops*, *what the world
looks like*, and *what is drawn*. A change in one cannot move another.

This is the reason `COSMETIC` exists at all. Drawing and audio do not affect
state, but they must be reproducible for screenshot comparison. Giving them
their own stream satisfies both.

### The master seed

`Game.master_seed: int`. It is set in this order:

1. A run loaded from a save takes the saved value.
2. A new run takes `generate` from the command line (`--seed=NNN`), when present.
3. Otherwise it takes one draw from `Rng32.new(Time.get_ticks_usec())`, stored
   so the run can be replayed.

The third case is the only non-deterministic draw in the game. It happens once,
before any state exists, and it is recorded in the save.

### Stream state is saved

The five `state` ints are written to the save slice. A loaded run resumes the
same stream positions it left. Re-deriving from the master seed alone would
restart each stream at draw zero and diverge.

The save envelope is owned by the save slice registry ADR. This ADR fixes only
what it contributes: `master_seed`, plus five 32-bit `state` values.

### Architecture Diagram

```text
Game.master_seed  ---> RngStreams._init(seed)
                          |
       +------------------+------------------+------------------+
       |                  |                  |                  |
     spawn             combat              loot              world
       |                  |                  |                  |
  waves, enemies    crits, tower fire   drops, marks      decoration,
  composition        damage jitter      chances           critter variants
                          |
                      cosmetic
                          |
                 particles, audio, placement
```

### The ban

`randf()`, `randi()`, `randi_range()`, `randf_range()` and `randomize()` are
**forbidden** in `scripts/core/` and `scripts/autoload/`. Cosmetic code calls
`Game.rng.cosmetic`.

## Alternatives Considered

### Alternative 1: One global stream, seeded once

- **Pros**: One `seed()` call. No code changes at the call sites.
- **Cons**: Every draw shifts every later draw. A particle count change alters
  wave composition. The determinism test passes, but it is brittle in exactly
  the way the project cannot afford.
- **Rejection Reason**: It makes cosmetic edits into balance edits.

### Alternative 2: `RandomNumberGenerator` per stream

- **Pros**: Built into the engine. No custom generator to maintain.
- **Cons**: `Rng32` exists to match the original Canvas2D build pixel for pixel.
  Two generators means two behaviours, and the sprite variants would drift.
- **Rejection Reason**: The project already owns a generator and a reason for it.

### Alternative 3: Seed only the balance harness

- **Pros**: Smallest change. System 34 becomes reproducible.
- **Cons**: The game itself stays irreproducible, so a bug report cannot be
  replayed. It also leaves the save with draws that cannot be re-derived.
- **Rejection Reason**: It fixes the test, not the game.

## Consequences

### Positive

- A run is replayable from a seed.
- A screenshot is reproducible, so `production/qa/evidence/` comparison works.
- A cosmetic change cannot alter a balance result.
- The ban is greppable, so the gate is mechanical.

### Negative

- 52 call sites change. Every one needs the right stream chosen.
- Five ints join the save, which needs a migration step.
- A contributor who reaches for `randf()` meets a test failure instead of a
  silent success.

### Neutral

- The distributions are unchanged. `Rng32` is uniform over [0, 1).

## Risks

- **A site is assigned the wrong stream.** A crit driven by `cosmetic` is still
  deterministic but conceptually wrong. Mitigation: the file table above assigns
  a stream per file, and the migration applies it in that order.
- **The mixer constants are edited.** A changed constant reseeds every later
  run and invalidates recorded evidence. Mitigation: the constants are commented
  "Never renumber".
- **A saved run resumes at a different state.** Mitigation: the five `state`
  ints are saved, and a round-trip test asserts equality after load.

## GDD Requirements Addressed

| Source | Requirement | How This ADR Addresses It |
|---|---|---|
| `architecture.md` | TR-03-001: a seeded run reproduces the state hash | The five streams and the master seed |
| `architecture.md` | Principle 5: seeded determinism is a test contract (`:604–609`) | The ban, and the state-hash test |
| `architecture.md` | TR-07-001: save round-trip | The five saved `state` ints |

## Performance Implications

- **CPU**: One `Rng32` call replaces one global call. `Rng32` does four 32-bit
  multiplies, which is more work than the global call. The sort and the wave
  logic are not the frame cost. Not measured.
- **Memory**: Five `Rng32` instances. Negligible.
- **Load Time**: None.
- **Network**: Not applicable.

## Migration Plan

1. Add `RngStreams` as `scripts/autoload/rng_streams.gd`, and `Game.rng`.
2. Add `Game.master_seed` and the `--seed=NNN` argument read.
3. Convert `game.gd`, `enemies.gd` and `enemy.gd` to `Game.rng.spawn` and
   `Game.rng.loot`.
4. Convert `dog.gd` and `towers.gd` to `Game.rng.combat`.
5. Convert `main.gd` and `fang_marks.gd` to `Game.rng.world`.
6. Convert `particles.gd` and `audio.gd` to `Game.rng.cosmetic`.
7. Add the five `state` ints to the save, with a migration for older saves.
8. Add the grep gate and the state-hash test.

**Rollback plan**: restore the global calls. The save gains five ints; an older
build ignores them. No other shape changes.

## Correction list

| File | Line | Correction |
|---|---|---|
| `docs/architecture/architecture.md` | 604–609 | The contract now passes. Rewrite "The test fails today." |
| `docs/architecture/architecture.md` | 448 | Coverage rises by one when this ADR is Accepted |

## Validation Criteria

- `TR-03-001`: two runs with seed 12345 and the same input script produce equal
  state hashes.
- A grep gate over `scripts/core/` and `scripts/autoload/` finds zero matches
  for `randf(`, `randi(`, `randi_range(`, `randf_range(` and `randomize(`.
- A save round-trip restores all five stream states, and the next draw after
  load equals the next draw before save.
- Adding a `cosmetic` draw leaves the `spawn` stream's next value unchanged.

## Related

- `scripts/autoload/rng.gd` — the existing `Rng32`
- `docs/architecture/architecture.md:604–609` — the contract this ADR satisfies
- ADR-0001, ADR-0002 — unrelated, but both are Accepted and set the format
