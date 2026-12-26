# Game Concept: The Long Night (Endless Mode)

*Created: 2026-12-06 · Status: Draft — v1.8 candidate · Mode addition to `design/gdd/game-concept.md`*

> **Relationship to the main concept.** This is a **new mode inside the existing
> game**, not a separate project. It reuses the dog, bite, dash, Fang Marks,
> towers, merchant, Rowan, art, audio and HUD unchanged. It adds three things:
> an endless wave generator, a Make Camp pause, and a path that bypasses the
> five-night cycle rollover. Shared pillars, art direction and the visual
> identity anchor live in `design/gdd/game-concept.md` and are referenced, not
> restated.

---

## Elevator Pitch

> One night that never ends. You hold the camp against an endless brood, and
> every few waves you pay for a brief pause to make camp — then go back into the
> dark. Your score is the wave you fell on.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Endless survival tower defense + action combat |
| **Platform** | Web / Browser (existing Godot web export) |
| **Engine** | Godot 4.7, GDScript — as pinned in `project.yaml` |
| **Target Audience** | Players who want a short, sharp, replayable score-chase on top of the shipped campaign |
| **Player Count** | Single-player |
| **Session Length** | One continuous night; 15–45 min typical, ends on death |
| **Monetization** | Not specified — no monetization decision is recorded |
| **Estimated Scope** | Small (3–5 weeks solo, full vision); MVP 1.5–2 weeks |
| **Comparable Titles** | *Plants v. Zombies* Survival: Endless, *Hades* (heat), *Vampire Survivors* (score-chase) |

---

## Core Fantasy

The watch that won't break. You are Sir Pip holding the line past the point any
sane camp would have given up — and the defence you built yourself is still
standing, wave after wave, until something new finally breaks it. The camp is
never reset and never handed back. What you lose stays lost.

---

## Unique Hook

**It's *Plants v. Zombies* Survival: Endless, AND ALSO a two-shift camp where
the hero is a dog whose own body is the thing you build.**

The "and also" is load-bearing: the lawn-persists / mowers-don't-return
structure is PvZ's, but the defence is a living dog with a Fang Mark build and
a human working the camp by day — except in endless, the day is gone and the
camp pause is all that remains of it.

---

## Player Experience Analysis (MDA)

### Target Aesthetics

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Challenge** | 1 | A night that never resets; every mistake permanently narrows the margin |
| **Sensation** | 2 | Firelight against blue night, hit flashes, particles, synthesized SFX (all shipped) |
| **Expression** | 3 | Make Camp picks, Fang Marks, free tower placement |
| **Discovery** | 4 | Endless-only enemy variants, build combinations the merchant doesn't explain |
| **Fantasy** | 5 | The loyal dog knight holding an impossible watch |
| **Submission** | 6 | Short runs, a single number to beat |
| **Narrative** | 7 | Minimal — the night has no arc by design |
| **Fellowship** | N/A | Single-player, no social layer |

### Key Dynamics

- Players push one more wave past the point where the camp is clearly failing,
  because the number is the only reward.
- Players re-plan their defence when the endless-only enemy punishes the tower
  family that was carrying them.
- Players ration the Make Camp pause: repair now, or spend on a pick that
  compounds.
- Players learn which losses are recoverable and which are permanent, and play
  accordingly.

### Core Mechanics

1. **Endless wave generator** — composes waves past night 5 from existing group
   data and a difficulty curve.
2. **Make Camp pause** — every 2 waves, a short paid pause: repair and one pick.
   No gathering, no full day.
3. **Persistence without reset** — towers, tiers, slots and marks never roll
   over.
4. **Spent safety nets** — a used ember (tent last-stand) never returns; tent
   HP does not refill at dawn.
5. **Rising costs** — each dawn costs more; each additional tower of the same
   family and tier costs more.
6. **Wave counter as score** — the only record; no unlocks, no currency
   outliving the run.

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
- [x] **Explorers** — mark and tower combinations, endless-only variants.
- [ ] **Socializers** — no social layer.
- [ ] **Storytellers** — no arc by design.

### Flow State Design

- **Onboarding**: the shipped first-watch tutorial carries over; endless opens
  at night 1 difficulty.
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

Waves escalate; every two waves, Make Camp: pay a rising cost to repair, take
one pick, return to the dark. The pause is short and every option costs
something, so it reads as a decision rather than a rest. This is where "one more
wave" starts.

### Session-Level (30–120 minutes)

One continuous night with no day phase. The stopping point is the wave you fell
on, and that number is the record. Runs are shorter than a five-night cycle
because there is no day to breathe in.

### Long-Term Progression

Your camp and mark build deepen while the night outpaces them. No
meta-progression: nothing carries between runs but your best wave count.

### Retention Hooks

- **Curiosity**: what the next endless-only variant does; which build survives
  longer.
- **Investment**: a camp that is entirely yours and is never reset.
- **Mastery**: a higher wave number, cleaner nights, a faster collapse
  understood.
- **Social**: none.

---

## Game Pillars

### Pillar 1: The night never resets

Everything you build persists; nothing you lose returns.

*Design test*: if a mechanic restores the camp to a prior state, this pillar
cuts it.

### Pillar 2: The pause is a decision, not a rest

Make Camp is short and every option costs something.

*Design test*: if a pause can be skipped without loss, it should be.

### Pillar 3: The number is the game

Waves survived is the only score. No unlocks, no currency that outlives the
run.

*Design test*: if something carries between runs, cut it.

### Pillar 4: Escalation by new problems

Pressure comes from new enemy behaviour and rising costs, not only bigger HP.

*Design test*: if a wave is harder only because numbers went up, add a wrinkle
or cut it.

### Pillar 5: A loss is legible

When the tent falls, the player can name which wave and what broke.

*Design test*: if you cannot explain your death, the wave was unfair.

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
| *Plants v. Zombies* — Survival: Endless | Lawn persists, mowers don't return, re-pick every 2 flags, rising upgrade costs, score = flags survived | The defender is a dog with a build axis; the pause is a camp, not a loadout screen | It is the closest existing shape to this mode, and the user named it as their reference |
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
| **Engine** | Godot 4.7, GDScript — pinned; web export already exists |
| **Key Technical Challenges** | The endless wave generator (must have no dead or unwinnable stretches); a rollover bypass that leaves shipped cycle behaviour intact; a web-safe endless save slot |
| **Art Style** | Inherited — no new art required beyond one endless-only enemy sprite |
| **Art Pipeline Complexity** | Low — one enemy variant at most |
| **Audio Needs** | Inherited; fully synthesized |
| **Networking** | None — local record only |
| **Content Volume** | 1 endless-only enemy variant, ~6–8 Make Camp picks, 2 cost curves |
| **Procedural Systems** | Endless wave composition, Make Camp offer seeding |

---

## Risks and Open Questions

### Design Risks
- With no day phase, the shipped **two-clock economy** pillar (Pillar 2 of the
  main concept) loses one clock. Berries still heal and still buy at Make Camp,
  so it survives in miniature — but this is the pillar most strained by the
  mode and needs a playtest.
- The generator can produce trivial or unwinnable stretches; Pillar 4 dies if
  the curve is only numbers.
- "Nothing comes back" may feel punishing rather than motivating if the first
  ten waves are too easy to feel the stakes. Open question: where does the
  first permanent loss usually land?

### Technical Risks
- `WaveRunner.new(day, cycle)` assumes a five-night cycle; the generator must
  extend past night 5 without changing shipped night behaviour.
- `_begin_new_cycle()` (`scripts/core/game.gd:1280`) performs the tower salvage
  and mark reset that endless cannot have. Endless needs its own path that
  bypasses it, rather than editing shipped cycle code.
- A separate endless save slot must survive a browser reload; it should reuse
  the existing save path, not introduce a new one.

### Market Risks
- **Not researched.** "Survive as many waves as you can" is a well-trodden
  shape; whether it finds an audience for this game is unverified.

### Scope Risks
- Solo development with a weeks-scale budget; any new art beyond one enemy
  sprite pushes it past the band.
- The harness sweep is not optional work — without it the curve is tuned by
  feel and Pillar 4 is unverified.

### Open Questions
- Does Make Camp every 2 waves feel like a decision or an interruption?
  (playtest)
- Does the endless-only enemy variant need new art, or can it reuse an existing
  sprite with data changes? (spike)
- What is the right first-wave difficulty so the mode is not trivial for a
  player with a finished campaign save? (sweep)

---

## MVP Definition

**Core hypothesis**: players find a continuous, pause-broken night worth
replaying for a higher wave number, and the Make Camp pause reads as a decision
rather than an interruption.

**Required for MVP** (1.5–2 weeks):
1. An endless wave generator running 20+ waves past night 5, with the existing
   difficulty curves.
2. The wave counter as the score, shown in the HUD and on the death screen.
3. A minimal Make Camp pause every 2 waves: pay to repair, pick 1 of 3.
4. No rollover — towers, tiers, slots and marks persist.
5. A harness sweep proving the first 20 waves have no dead stretch.

**Explicitly NOT in MVP**:
- The endless-only enemy variant.
- Rising dawn and tower cost curves.
- The spent-ember rule.
- A separate endless save slot.

### Scope Tiers

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **MVP** | 20+ endless waves | Generator, wave score, minimal Make Camp, no rollover, sweep | 1.5–2 weeks solo |
| **Full Vision** | Unbounded waves | + endless-only enemy variant, both cost curves, spent-ember rule, separate endless save slot, full harness pass, run-and-observe playthrough | 3–5 weeks solo |
| **If time runs out** | MVP + cost curves | The mode is already endless and already scored | ~2–2.5 weeks |

**Never cut**: the generator, the wave score, and the no-rollover rule. Without
those the mode is not a mode.

---

## Visual Identity Anchor

Inherited from the main concept: **Firelight and Moonblue**. No new direction.
Two mode-specific additions:

1. **The wave counter is the brightest UI element at night** — it is the score
   and the only progress bar. *Design test*: if a player cannot tell their
   current wave without reading small text, the HUD is wrong.
2. **A spent safety net is visible on the camp** — a used ember leaves a visible
   mark on the fire or tent. *Design test*: if a permanent loss is invisible, it
   was not really permanent.

---

## Next Steps

1. `/setup-engine` — already pinned to Godot 4.7; verify the web export still
   builds
2. `/map-systems` — add endless to the systems index as its own mode
3. `/design-system` — a GDD for the endless wave generator and Make Camp
   (formulas for both cost curves)
4. `/create-architecture` — how the endless path bypasses the cycle rollover
   without touching shipped behaviour
5. `/architecture-decision` — ADRs for: the generator's difficulty model; the
   save slot decision
6. `/create-stories` — MVP items first, then full-vision tiers
7. `/dev-story` — the endless wave generator is the riskiest piece; build it
   first with its sweep
