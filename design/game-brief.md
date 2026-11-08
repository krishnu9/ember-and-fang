---
status: reverse-documented
source: scripts/core
date: 2026-11-08
commit: d8fb3a7
milestone: v1.1
---

# Game Brief: Ember & Fang

> **Reverse-documented from implementation** — generated from `scripts/core` at
> commit `d8fb3a7`. v1.0 (the five-night port) is complete; the sections below
> describe the **next** milestone. Intent confirmed by the author on 2026-11-08.
> The project now loads Aseprite sprites from `assets/sprites`; the world
> background and icons are still generated in code.

**One-sentence pitch:** A small dog knight guards his sleeping human's camp by
night, while the human works it by day, against escalating spider waves.

## Core loop
- **Day** — gather wood, stone, berries and herbs, spend them on towers or camp
  upgrades, and give Sir Rowan his order for the day.
- **Night** — survive three waves while Sir Rowan sleeps; repair, upgrade or
  salvage between them.
- **Dawn** — collect salvage, nodes regrow, the next night starts harder.

## Player goal & fail state
- **Goal:** survive the nights. The run currently ends at night 5, a placeholder
  for a longer campaign.
- **Fail:** tent HP reaches 0. Player KO is recoverable — 8s down, respawn at the
  tent with 55% HP and 2.4s invulnerability.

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

## Out of scope
- No meta-progression or between-run unlocks in v1.1.
- No save slots beyond the best night and the new mid-run save.
- No new sprite production: actors use the existing Aseprite sprite set plus
  procedural drawing. Audio stays synthesized in code.

## Build order

1. Balance + harness *(no dependencies)*
2. Technical hardening *(after 1, so the tuning lands in known code)*
3. Sir Rowan, Day Foreman *(after 2, so orders are data not branches)*
4. Campaign arc *(after 3, so the arc can show Rowan's routine)*
5. Content expansion *(after 4, on the shared data tables)*
6. Playtest *(last, on the full v1.1 build)*

---

**Who it's for:** tower-defense players who want a short, readable run with
action combat and a light day-management layer.

**Pillars:** readable night pressure; a two-clock economy where berries both
heal and build; two hands, two shifts — the human works the day, the dog guards
the night; every loss is recoverable except the tent.
