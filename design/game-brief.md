---
status: reverse-documented
source: scripts/core
date: 2026-11-08
commit: d8fb3a7
milestone: v1.2
---

# Game Brief: Ember & Fang

> **Reverse-documented from implementation** — generated from `scripts/core` at
> commit `d8fb3a7`, updated for the v1.2 cycle pass. v1.1 (the five-night
> campaign) is complete; the sections below describe the **current** milestone.
> Intent confirmed by the author on 2026-11-08.
> The project now loads Aseprite sprites from `assets/sprites`; the world
> background and icons are still generated in code.

**One-sentence pitch:** A small dog knight guards his sleeping human's camp by
night, while the human works it by day, against escalating spider waves.

## Core loop
- **Day** — gather wood, stone, berries and herbs, spend them on towers or camp
  upgrades, and give Sir Rowan his order for the day.
- **Night** — survive three waves while Sir Rowan sleeps; repairs only — no
  building, upgrading, camp work or gathering between waves.
- **Dawn** — collect salvage, nodes regrow, the next night starts harder.
- **Cycle** — night 5 ends a five-night cycle. The camp keeps its dog upgrades,
  build slots and tent/fire tiers; towers are salvaged at half price, resources
  reset to the starting stock plus a capped dawn cache, and the next cycle
  starts at night 1 with heavier enemies.

## Player goal & fail state
- **Goal:** survive as many cycles as possible. Each cycle is harder.
- **Fail:** tent HP reaches 0. From cycle 2 the run rewinds to that cycle's dawn
  checkpoint; losing the tent before a checkpoint exists (cycle 1) ends the run.
  Player KO is recoverable — 8s down, respawn at the tent with 55% HP and 2.4s
  invulnerability.

## MVP — v1.1 scope

1. **Balance + harness** — simulate seeded runs headlessly, report per-night
   difficulty, then tune the 1.16× HP curve, +5%/night damage, 1.25 speed cap
   and berry supply.
2. **Technical hardening (scoped)** — move enemy, tower and wave tables out of
   `const DEFS` into data files; add a versioned mid-run save and per-system
   regression tests.
3. **Sir Rowan, Day Foreman** — one order per day: Gather, Fortify, Scout or
   Rest. He walks to the job; each order has a real effect and repeating one
   gives diminishing returns.
4. **Campaign arc** — named nights, Widow foreshadowing from night 2, Rowan's
   routine evolving across the run, and a dawn epilogue.
5. **Content expansion** — two new enemy types and one new tower, driven from
   the new data tables.
6. **Playtest** — a local build, five external testers, and a structured report
   that decides what comes after v1.1.

## MVP — v1.2 scope

1. **Cycles** — five-night cycles with harder enemies each time. Ember (camp
   fire), Fang (dog weapon/armor), build slots, tent level and camp tier cap
   carry over; towers are salvaged at 50%; resources reset plus a 25% dawn
   cache. A tent loss rewinds to the cycle dawn checkpoint.
2. **Slots** — two build slots at the start, awarded on first clears of nights
   2, 4 and 5, capped at five, carried across cycles.
3. **Repair-only nights** — night menial work is repairs only.
4. **Difficulty** — data-driven enemy HP and damage scaling per night and per
   cycle, so passive defence fails and an engaged player clears a cycle.
5. **Multi-phase Widow** — enrages below half HP and summons faster brood.
6. **Art identity** — a Sir Rowan sprite, and visibly different upgraded tower,
   tent and camp tiers.
7. **Cycle save** — save schema v3 keeps the cycle, slots, checkpoint and Rowan
   state; v1 and v2 saves migrate.

## Out of scope
- No between-*session* meta-progression: cycles continue one run, they do not
  unlock anything for a fresh save.
- No save slots beyond the best night, the current run and its cycle checkpoint.
- Actor art comes from the committed Aseprite set plus procedural drawing; no
  runtime texture generation beyond the world background and icons. Audio stays
  synthesized in code.

## Build order

v1.1 (complete):

1. Balance + harness *(no dependencies)*
2. Technical hardening *(after 1, so the tuning lands in known code)*
3. Sir Rowan, Day Foreman *(after 2, so orders are data not branches)*
4. Campaign arc *(after 3, so the arc can show Rowan's routine)*
5. Content expansion *(after 4, on the shared data tables)*
6. Playtest *(last, on the full v1.1 build)*

v1.2 (complete):

1. Difficulty and slot data *(foundation for everything after)*
2. Slots, repair-only nights, economy and the dawn cache
3. Enemy pressure and the multi-phase Widow
4. Cycle loop, carryover and checkpoint
5. Save v3 and migration
6. Art tiers and Sir Rowan's sprite
7. Active-policy balance harness and the full regression pass

---

**Who it's for:** tower-defense players who want a short, readable run with
action combat and a light day-management layer.

**Pillars:** readable night pressure; a two-clock economy where berries both
heal and build; two hands, two shifts — the human works the day, the dog guards
the night; every loss is recoverable except the tent.
