# Game Concept: The Long Night (Endless Mode)

*Created: 2026-12-06 · Revised: 2026-12-23 after director review · Status: Approved by the user 2026-12-23, v1.8 · Mode addition to `design/gdd/game-concept.md`*

> **Relationship to the main concept.** This is a **new mode inside the existing
> game**, not a separate project. It reuses the dog, bite, dash, Fang Marks,
> towers, merchant, Rowan, art and audio. It adds an endless wave generator, a
> Make Camp pause, its own save and record, and a mode choice on the title.
> Exact rules live in `endless-run-rules.md`; if the two disagree, that file wins.
> Shared pillars, art direction and the visual identity anchor live in
> `design/gdd/game-concept.md` and are referenced, not
> restated.

---

## Elevator Pitch

> One last day to prepare, then a night that never ends. Every five waves you make
> camp, choose what to fix and what to risk, and go back into the dark. Your score
> is the number of waves you cleared.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Endless survival tower defense + action combat |
| **Platform** | Web / Browser (existing Godot web export) |
| **Engine** | Godot 4.7, GDScript — as pinned in `project.yaml` |
| **Target Audience** | Players who want a short, sharp, replayable score-chase on top of the shipped campaign |
| **Player Count** | Single-player |
| **Session Length** | One day, then one night; 15–45 min target, not yet measured |
| **Monetization** | Not specified — no monetization decision is recorded |
| **Scope** | Eleven stories; see `production/epics/the-long-night/EPIC.md` |
| **Comparable Titles** | *Plants v. Zombies* Survival: Endless, *Hades* (heat), *Vampire Survivors* (score-chase) |

---

## Core Fantasy

The watch that won't break. You are Sir Pip holding the line past the point any
sane camp would have given up — and the defence you built yourself is still
standing, wave after wave, until something new finally breaks it. The camp is
never reset, and nothing is restored for free.

---

## Unique Hook

**It's *Plants v. Zombies* Survival: Endless, AND ALSO a two-shift camp where
the hero is a dog whose own body is the thing you build.**

The "and also" is load-bearing: the lawn-persists / mowers-don't-return
structure is PvZ's, but the defence is a living dog with a Fang Mark build and
a human working the camp by day — except in endless there is only one day, and
after it the camp pause is all that remains.

---

## Player Experience Analysis (MDA)

### Target Aesthetics

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Challenge** | 1 | A night that never resets; every mistake permanently narrows the margin |
| **Sensation** | 2 | Firelight against blue night, hit flashes, particles, synthesized SFX (all shipped) |
| **Expression** | 3 | Make Camp picks, Fang Marks, free tower placement |
| **Discovery** | 4 | New wave shapes as the night deepens, build combinations the merchant doesn't explain |
| **Fantasy** | 5 | The loyal dog knight holding an impossible watch |
| **Submission** | 6 | Short runs, a single number to beat |
| **Narrative** | 7 | Minimal — the night has no arc by design |
| **Fellowship** | N/A | Single-player, no social layer |

### Key Dynamics

- Players push one more wave past the point where the camp is clearly failing,
  because the number is the only reward.
- Players re-plan their defence when a new wave shape punishes the towers
  that were carrying them.
- Players ration the Make Camp pause: repair now, or spend on a pick that
  compounds.
- Players learn which losses are recoverable and which are permanent, and play
  accordingly.

### Core Mechanics

1. **Last Daylight** — one 90-second day to gather and build. The starting stock
   cannot buy a tower, so the mode cannot open at night.
2. **Endless wave generator** — authored wave shapes that unlock as the night
   deepens, with its own difficulty curve.
3. **Make Camp** — after every fifth wave, an untimed pause: salvage, repair,
   build, one purchase and one free pick of three.
4. **Persistence without reset** — towers, tiers, slots and marks never roll over.
5. **No free healing** — the tent and dog recover only through something spent
   or chosen.
6. **Waves cleared as score** — one record; nothing else outlives the run.

---

## Player Motivation Profile

| Need | How This Mode Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** | Make Camp picks, free tower placement, the choice to push or pay | Core |
| **Competence** | The wave count is a pure skill number; every death is explainable | Core |
| **Relatedness** | The camp persists, so it feels like yours — as in PvZ's held lawn | Supporting |

### Player Type Appeal

- [x] **Achievers** — the wave record is the entire goal.
- [x] **Competitors (self-vs-self)** — beating your own best, no leaderboard in
  scope.
- [x] **Explorers** — mark and tower combinations, later wave shapes.
- [ ] **Socializers** — no social layer.
- [ ] **Storytellers** — no arc by design.

### Flow State Design

- **Onboarding**: the shipped first-watch tutorial carries over; endless opens
  with a normal day, then night 1 difficulty.
- **Difficulty scaling**: a generator curve with a harness sweep proving no dead
  or unwinnable stretches.
- **Feedback clarity**: wave counter, wave pips, the existing hit flashes and
  mark signatures.
- **Recovery from failure**: none by design — a tent loss ends the run. That is
  the mode.

---

## Core Loop

### Moment-to-Moment (30 seconds)

Unchanged from the shipped game: bite, dash, bark, eat, repair. No new verbs —
the mastery is in allocation, not input.

### Short-Term (5–15 minutes)

Waves escalate; every five waves, Make Camp: collect salvage, choose what to
repair, take one pick, return to the dark. There is never enough for everything,
so it reads as a decision rather than a rest. This is where "one more
wave" starts.

### Session-Level (15–45 minutes)

One day, then one continuous night. The number of waves cleared is the record. Runs are shorter than a five-night cycle
because there is no day to breathe in.

### Long-Term Progression

Your camp and mark build deepen while the night outpaces them. No
meta-progression: nothing carries between runs but your best wave count.

### Retention Hooks

- **Curiosity**: what the next wave shape does; which build survives
  longer.
- **Investment**: a camp that is entirely yours and is never reset.
- **Mastery**: a higher wave number, cleaner nights, a faster collapse
  understood.
- **Social**: none.

---

## Game Pillars

### Pillar 1: The night never resets

Everything you build persists; nothing is restored for free.

*Design test*: if a mechanic restores the camp without a cost or a choice, this
pillar cuts it.

### Pillar 2: The pause is a decision, not a rest

Make Camp is untimed, but every option costs something, even if only the
options refused.

*Design test*: if the player can take everything on offer, the camp is too rich.

### Pillar 3: The number is the game

Waves cleared is the only score. No unlocks, no currency that outlives the
run.

*Design test*: if something carries between runs, cut it.

### Pillar 4: Escalation by new problems

Pressure comes from new wave shapes, backed by steadily rising HP.

*Design test*: until wave 30, some new shape should always be close. HP climbs
steadily from wave 10 so that every run ends; that is a deliberate exception.

### Pillar 5: A loss is legible

When the tent falls, the player can name which wave and what broke.

*Design test*: if you cannot explain your death, the wave was unfair.

### Exception to main Pillar 4

Main Pillar 4 says a loss should rewind, not delete. This mode breaks that on
purpose. Approved 2026-12-23 and added to `game-concept.md`:

> *Mode exception: The Long Night has no checkpoint. A tent loss ends the run, and
> the title says so before the player starts. Dog KO remains an 8 s downtime. This
> exception applies to no other mode.*

### Anti-Pillars

- **NOT a meta-progression mode**: no unlocks, no currency between runs.
- **NOT a second content tier**: no new tower families, mark families or art
  passes — data tables and existing systems only.
- **NOT a balance rewrite**: endless changes the wave generator and the camp
  pause, not the shipped night-1-to-5 tuning.
- **NOT a faster clock**: no speed-up of the bite, dash or day/night rhythm.
- **NOT a leaderboard mode**: local record only; no network, no accounts.

---

## Inspiration and References

| Reference | What We Take | What We Do Differently | Why It Matters |
| ---- | ---- | ---- | ---- |
| *Plants v. Zombies* — Survival: Endless | Lawn persists, mowers don't return, a re-pick between groups of waves, score = flags survived | The defender is a dog with a build axis; the pause is a camp, not a loadout screen | It is the closest existing shape to this mode, and the user named it as their reference |
| *Hades* | Difficulty as a ladder of the player's own choices | No between-run meta-progression | Proves depth can come from constraint, not content |
| *Hollow Knight* | Earned difficulty; atmosphere carrying the weight | No exploration layer in this mode | The user's stated taste for fair, readable challenge |

*Sources for the PvZ mechanics: [PvZ Wiki — Survival: Endless](https://plantsvszombies.wiki.gg/wiki/Survival%3A_Endless), [StrategyWiki — Survival Mode](https://strategywiki.org/wiki/Plants_vs._Zombies/Survival).*

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Gaming experience** | Mid-core |
| **Time availability** | 15–45 minute sessions, often in a browser tab |
| **Platform preference** | Web; the desktop build runs the same mode |
| **Current games they play** | *Plants v. Zombies*, *Hollow Knight*, survival score-chasers |
| **What they're looking for** | A short, sharp run with a number worth beating |
| **What would turn them away** | Long sessions, meta-progression grind, opaque deaths |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Engine** | Godot 4.7, GDScript — pinned; the web export preset is not in the repository and needs checking |
| **Key Technical Challenges** | The endless wave generator (must have no dead or unwinnable stretches); a rollover bypass that leaves shipped cycle behaviour intact; separate saves; browser frame time with crowds |
| **Art Style** | Inherited — no new sprites |
| **Art Pipeline Complexity** | None |
| **Audio Needs** | Inherited; fully synthesized |
| **Networking** | None — local record only |
| **Content Volume** | About 14 wave shapes, 3 kinds of camp pick, 1 difficulty curve |
| **Procedural Systems** | Endless wave composition, Make Camp offer seeding |

---

## Risks and Open Questions

- **Two-clock economy (main Pillar 2):** with one day only, berries carry this
  pillar at camp, where they either heal the dog or buy a mark. Needs a playtest.
- **Runs that never end, or players who go broke:** checked by the endless sweep.
- **Early waves too easy to care about:** the sweep finds dead stretches; the
  playtest finds boring ones.
- **One mode wiping the other's save:** separate files, built first.
- **Browser speed with many spiders:** measured before crowd sizes are tuned.
- **Audience:** not researched.

---

## Scope

The build order, sweep targets and cut line are in
`production/epics/the-long-night/EPIC.md`.

**Cut on 2026-12-23, with reasons:**

| Cut | Why |
|---|---|
| Spent ember / tent last-stand | The game has no such safety net to spend |
| Endless-only spider (39) | Needs new art; wave shapes and rising HP do its job |
| Rising price curves (38) | Flat income against rising HP already squeezes the player |

**Never cut:** the generator, separate saves, the score and the sweep.

---

## Visual Identity Anchor

Inherited from the main concept: **Firelight and Moonblue**. One addition:

**The wave number is the largest number on the HUD.** The earlier draft said
*brightest*, which would compete with the fire and the dog. *Design test*: if a
player cannot tell their wave at a glance, the HUD is wrong.

---

## Next Steps

1. User reviews this set and settles the open decisions.
2. Add the approved Pillar 4 exception to `game-concept.md` and update
   `systems-index.md`.
3. Story 001.
