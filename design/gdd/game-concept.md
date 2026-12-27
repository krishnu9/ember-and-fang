# Game Concept: Ember & Fang

> **Describes the earlier WASD game.** The main game is now the lantern version;
> its brief is `design/game-brief.md`.

*Created: 2026-11-10*
*Status: Draft — migrated from design/game-brief.md; v1.1–v1.5 shipped, v1.6 scoped*

---

## Elevator Pitch

> A pixel-art tower defense where a small dog knight guards his sleeping
> human's camp by night, and every dawn chooses what kind of weapon his own
> body becomes.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Tower defense + action combat + light day management |
| **Platform** | PC (Godot 4.7); a web export exists |
| **Target Audience** | Tower-defense and action-RPG players who want a short, readable run that becomes a personal build |
| **Player Count** | Single-player |
| **Session Length** | One five-night cycle (estimated 20–40 min); a run continues across cycles |
| **Monetization** | Not specified — no monetization decision is recorded |
| **Estimated Scope** | Medium (multi-milestone, solo; v1.6 presentation 7.5–9.5 weeks, per the forward plan below) |
| **Comparable Titles** | *Kingdom Rush*, *Hades*, *Dome Keeper* |

---

## Core Fantasy

You are Sir Pip, a small dog knight holding the line while the human who
raised you sleeps. The fantasy is loyalty and competence: the camp is warm,
the woods are not, and you are the only thing standing between them. The day
belongs to your human, the night belongs to you.

The second half of the fantasy is self-authorship. Every dawn you decide how
your body fights — a burning bite, a cleaving arc, a thorned dash — so the dog
who fights on night 5 is visibly not the dog who fought on night 1.

---

## Unique Hook

**It's *Kingdom Rush*, AND ALSO a two-shift camp where the hero is the dog and
his own body is the thing you build.**

The "and also" is load-bearing: towers defend the tent, but the dog is a
mobile combatant with a build of his own. The human builds the camp; the dog
builds himself. Two runs with the same towers play differently because the dog
fights differently, not because he hits harder.

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Challenge** | 1 | Escalating waves, five-night cycles, a multi-phase Widow, a difficulty wall that moves with the player |
| **Sensation** | 2 | Pixel art, firelight against blue night, hit flashes, particles, synthesized SFX |
| **Expression** | 3 | Fang Mark builds, free tower placement, camp upgrade order |
| **Fantasy** | 4 | Dog knight, sleeping human, a camp that feels lived in |
| **Narrative** | 5 | Named nights, Rowan's routine, Widow foreshadowing, the dawn epilogue |
| **Discovery** | 6 | Mark synergies, Scout reports, the Widow's signatures |
| **Submission** | 7 | A cycle is a sitting; readable HUD and short runs |
| **Fellowship** | N/A | Single-player, no social layer |

### Key Dynamics

- Players experiment with mark combinations and discover synergies the merchant
  does not explain.
- Players place towers to cover lanes rather than to fill every slot.
- Players trade day economy against night defense — gathering now versus
  repairing later.
- Players learn to read the Widow's phase change and hold a cooldown for it.

### Core Mechanics

1. **Two-shift day/night loop** — gather and build by day, repair and fight by
   night, with different verbs in each phase.
2. **Action combat** — bite, dash, bark and eat, with marks that change timing,
   targeting or a resource.
3. **Tower defense** — three tower families, three tiers each, free placement
   on buildable ground, salvage for half price.
4. **Fang Marks** — a merchant pool of family marks and Widow signatures that
   define the dog's build for a cycle.
5. **Cycle carryover** — camp tiers, slots and marks carry or reset on a
   five-night boundary, with harder enemies each cycle.

---

## Player Motivation Profile

### Primary Psychological Needs Served

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** | Free tower placement, mark purchases, Rowan's daily order, the choice to gather or fortify | Core |
| **Competence** | Wave reading, kiting, cooldown timing, cycle survival | Core |
| **Relatedness** | Sir Pip and Rowan's two-shift partnership; the camp as a place | Supporting |

### Player Type Appeal (Bartle Taxonomy)

- [x] **Achievers** — cycles survived, marks collected, camp tiers completed.
- [x] **Explorers** — mark synergies, Scout reports, the Widow's signatures.
- [ ] **Socializers** — no social layer.
- [ ] **Killers/Competitors** — no PvP or leaderboards.

### Flow State Design

- **Onboarding curve**: the first-watch tutorial marks a target and teaches
  gather, build and fight in the first day/night pair.
- **Difficulty scaling**: data-driven HP and damage per night and cycle; the
  active policy clears cycle 1, and the wall moves to cycle 3.
- **Feedback clarity**: HUD state, wave pips, hit flashes, mark colour and
  particle signatures, and a merchant detail pane.
- **Recovery from failure**: player KO is an 8 s downtime, not a loss; a tent
  loss in cycle 1 ends the run, and from cycle 2 it rewinds to that cycle's dawn
  checkpoint.

---

## Core Loop

### Moment-to-Moment (30 seconds)

Gather at a node, bite a spider, dash out of a web, repair a tower, eat a
berry. The verbs are short and the feedback is immediate: hit flash, knockback,
particles, sound.

### Short-Term (5–15 minutes)

A day/night pair. The day is a route through resource nodes and a build or
upgrade decision; the night is three waves with a repair window between them.
The pair ends at dawn with salvage and regrowth.

### Session-Level (30–120 minutes)

A five-night cycle. The player ends with a camp that reflects their choices,
a mark build, and a decision about whether to continue into a harder cycle.

### Long-Term Progression

Cycles. Camp tiers, slots and marks carry or reset at the boundary; the Widow's
signature is the only mark that survives a rollover. The long-term goal is to
survive as many cycles as possible.

### Retention Hooks

- **Curiosity**: the Widow, the next cycle's modifiers, marks not yet seen.
- **Investment**: camp upgrades and a mark build the player does not want to lose.
- **Social**: none.
- **Mastery**: the moving difficulty wall, cleaner nights, faster clears.

---

## Game Pillars

### Pillar 1: Readable night pressure

The night must be legible: the player can see where the threat is, what it is
doing, and what they can do about it.

*Design test*: if a choice makes the night harder to read but more "realistic",
this pillar says keep it readable.

*Failure-attribution test*: if the player cannot name what hit them and what
they could have done about it, the night failed — however good it looked.

*P1/P3 tie-break*: readability wins on **information** (what is happening);
Pillar 3 wins on **choice space** (what the player can build). An expressive
mark that cannot be read is redrawn; a threat that cannot be seen is lit or
silhouetted.

### Pillar 2: A two-clock economy

Berries both heal and build. Every resource decision trades the night against
the day.

*Design test*: if a new resource only does one thing, this pillar says give it
a second clock before adding it.

### Pillar 3: Two hands, two builds

The human builds the camp; the dog builds himself. The dog's build is the
player's expression, not a flat damage number.

*Design test*: if a mark makes the bite hit harder but not differently, this
pillar says reject it.

### Pillar 4: A loss costs the cycle, not the build — until the first checkpoint

Player KO is an 8 s downtime, not a failure. The tent reaching 0 HP is the only
failure state, and it costs the cycle's progress, not the build: from cycle 2
the run rewinds to that cycle's dawn checkpoint, restoring the cycle's economy
while keeping the marks earned in that cycle. Cycle 1 is the exception — before
a checkpoint exists, a tent loss ends the run. There is no victory state; the
run is endless and the goal is cycles survived.

*Design test*: if a new failure state deletes progress instead of rewinding it,
this pillar says make it recoverable or cut it.

*Mode exception: The Long Night has no checkpoint. A tent loss ends the run, and
the title says so before the player starts. Dog KO remains an 8 s downtime. This
exception applies to no other mode.*

### Anti-Pillars (What This Game Is NOT)

- **NOT a meta-progression game**: no between-session unlocks; cycles continue
  one run.
- **NOT a weapon-tree or loadout game**: the bite stays the weapon; Fang Marks
  are the only build axis.
- **NOT a mark-crafting or rarity game**: no crafting, reroll currency,
  inventory cap, removal, respec, selling or rarity tiers.
- **NOT a second-NPC game**: Rowan is the only human; no tabbed merchant UI
  beyond upgrades, marks and trades.
- **NOT a tower-modifier game**: marks do not affect towers, Rowan or resource
  gains.
- **NOT a full style reset**: the palette, resolution and 1px-outline pixel
  style are fixed.

---

## Inspiration and References

| Reference | What We Take From It | What We Do Differently | Why It Matters |
| ---- | ---- | ---- | ---- |
| *Hades* | The 1-of-3 boon choice and stacking modifiers | The choice is a merchant's stock, not a between-chamber modal; no meta-progression | Proves a build axis can carry a short run |
| *Kingdom Rush* | Readable tower silhouettes, lane framing, night contrast | The hero is a dog with his own build; the camp has a day shift | Proves readable defense can coexist with action combat |
| *Dome Keeper* | A short run defending a fixed base | A day/night two-shift camp and a mark build rather than pure mining | Proves a compact defend-and-upgrade loop |

**Non-game inspirations**: campfire nights, working dogs, and the quiet of a
sleeping camp.

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Age range** | Not specified |
| **Gaming experience** | Mid-core |
| **Time availability** | 20–40 minute sessions on weeknights; longer sessions on weekends |
| **Platform preference** | PC; a web build is available for quick sessions |
| **Current games they play** | *Kingdom Rush*, *Hades*, tower-defense/roguelite hybrids |
| **What they're looking for** | A short, readable run that becomes a personal build |
| **What would turn them away** | Long sessions, meta-progression grind, opaque systems |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Recommended Engine** | Godot 4.7, GDScript, GL Compatibility — pinned and vendored |
| **Key Technical Challenges** | Visual cohesion between native 2× sprites and procedural props; night readability; deterministic balance harness |
| **Art Style** | Pixel art, native 2×, 1px ink outline, three-value shading |
| **Art Pipeline Complexity** | Medium — Aseprite Lua generators plus a seeded runtime background |
| **Audio Needs** | Minimal–moderate, fully synthesized in code |
| **Networking** | None |
| **Content Volume** | 12 Fang Marks, 3 tower families × 3 tiers, 5 enemy types + 1 boss, 5-night cycles, seeded worlds |
| **Procedural Systems** | Seeded world layout, wave composition, merchant offers, node variants |

---

## Risks and Open Questions

### Design Risks
- Cycle 3 is the difficulty wall; the active policy dies most often on night 14.
- The merchant price table is unvalidated because the daily cap binds first.
- A dominant mark could flatten the build axis; the harness thresholds are the guard.

### Technical Risks
- The v1.6 prop pipeline must replace procedural drawing without breaking
  y-sort, anchors or the 960×540 integer scale.
- Night grading must raise readability without washing out the campfire mood.
- The suite must stay deterministic as art and light code changes.

### Market Risks
- Tower defense is a saturated genre with strong pixel-art incumbents.
- The dog-knight hook is distinctive, but the store page has to communicate it fast.

### Scope Risks
- Solo development; the v1.6 art pass is asset-heavy.
- 8-direction and attack/block/hurt/die sets are deferred and will be a second art sprint.
- Separate music/SFX muting is agreed but deferred beyond v1.5.

### Open Questions
- Does the v1.6 light/grade pass fix night readability without a prop redraw? (spike first)
- Does the cycle-3 wall move with the v1.5 lane changes? (sweep evidence)
- Are the merchant prices correct once the daily cap is lifted? (playtest)
- When does the 8-direction animation set earn its cost? (after v1.6 evidence)

---

## MVP Definition

**Core hypothesis**: players find the day/night defend-and-build loop engaging
for a five-night cycle, and want another cycle with a different mark build.

The original MVP was v1.1 and is complete: balance harness, Sir Rowan's orders,
the campaign arc, content expansion and a playtest.

**Required for MVP** (shipped):
1. A day/night loop with distinct verbs.
2. A tower-defense night with readable waves.
3. A dog with action combat and a build axis.
4. A camp that carries progress between nights.
5. A balance harness and a playtest loop.

**Explicitly NOT in MVP** (later milestones):
- Cycles (v1.2), Fang Marks (v1.3), merchant and free slots (v1.4),
  refinement (v1.5), the visual pass (v1.6).

### Scope Tiers

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **MVP** | One five-night campaign | Core loop, Rowan, content expansion | Complete (v1.1) |
| **Vertical Slice** | Cycles and carryover | Slots, difficulty scaling, Widow phases | Complete (v1.2) |
| **Alpha** | Marks, merchant, free slots, refinement | Full build axis and camp ownership | Complete (v1.3–v1.5) |
| **Full Vision — Presentation** | Native 2× world, grading and atmosphere | The seven v1.6 items | v1.6: 7.5–9.5 weeks solo (plan below) |
| **Full Vision — Animation** | 8-direction movement; attack, block, hurt and die sets | Deferred; second art sprint | Not scheduled — gated on v1.6 evidence |

### v1.6 Forward Plan (presentation)

Solo, no external deadline. The band starts at M1 and assumes the art bible and
the v1.6 stories already exist (see Next Steps); it does not include them.
Bands are planning estimates and are not a commitment.

| # | Milestone | Content | Estimate | Exit evidence |
| ---- | ---- | ---- | ---- | ---- |
| M1 | Night-grade spike | Parameterise the night RGB in `light_map.gd`, lift the ambient floor; no props | 2–3 days | Four phase screenshots identifiable without the HUD |
| M1b | Prop pipeline spike | 2–3 representative props end-to-end through the ground/prop split, the `(y, rank, x, id)` sort, the anchor table and a dedicated RNG stream | 3–5 days | A measured props-per-day rate and a known-good integration path |
| M2 | Vegetation and world assembly | 16–20 native-2× props at the M1b-measured rate; full ground/prop split | 1.5–2 weeks | Silhouette test on every prop; suite green; full-screen seam capture |
| M3 | Camp and economy | Tent ×4, campfire ×4, node states, pickups ×4 | 1.5–2 weeks | Camp reads at 960×540; seam capture |
| M4 | Build and combat feedback | Placement ring, salvage marker, arrows, fireballs, impact decals | 1 week | Feedback visible at night; seam capture |
| M5 | Ground and decals | Rebake 960×540: tiled ground, clearing edge, path, decals | 1 week | Background is exactly 960×540; seam capture |
| M6 | Atmosphere | Contact shadows, embers, fireflies, mist, native-2× vignette | 1 week | Before/after capture; seam capture |
| M7 | Evidence and close | Screenshot matrix, deterministic suite, desktop and web perf capture | 3–4 days | All v1.6 evidence retained; zero mixed-fidelity families |

**Cut ladder** — cut from the bottom when the band slips; the days saved are the
buffer, roughly 8–11 working days in total:

| # | Cut | Saves |
| ---- | ---- | ---- |
| 1 | Fireflies and mist (M6) — atmosphere survives without them | 2–3 days |
| 2 | Background decals (M5) — keep ground and path | 2 days |
| 3 | Camp tier variants ×4 → ×2 (M3) | 2–3 days |
| 4 | Impact decals (M4) | 1–2 days |
| 5 | Bush and herb counts (M2) | 1 day |

**M2 floor**: never fewer than one prop per family (tree, pine, rock, bush,
herb) — eight props minimum. An M2 slip reduces to the floor **by omission**;
it never reverts a family to the procedural bake.

**Never cut**: M1, M1b, M2, and the phase-screenshot evidence. Without the grade
and the world assembly the pass does not exist.

**No-mixed-fidelity seam**: each prop family swaps as a set — vegetation (M2),
camp and economy (M3), ground and decals (M5), atmosphere (M6). Until a set is
ready, that family keeps the procedural bake, so an interim build may mix
families; that is expected, not a defect. **"Ships"** means a build handed to
playtesting or release. A shipped build never mixes native-2× and 2×-upscaled
procedural props: M7 is the zero-mixed-families gate, and every M2–M6 exit adds
a full-screen seam capture.

---

## Visual Identity Anchor

**Direction: Firelight and Moonblue**

**One-line rule**: warm firelight holds the camp; cold moonlight defines the
threat.

**Supporting principles**

1. **Silhouette first** — every actor and prop must read as a black shape at
   960×540. *Design test*: if a prop needs colour to be identified, redraw it.
2. **Native 2× before upscale** — new world art is authored at native 2×, never
   scaled from 1×. *Design test*: if a prop is a 2× upscale, it is not done.
3. **Light tells the phase** — dawn gold, day neutral, dusk purple, night blue;
   firelight is the only warm light at night. *Design test*: if a screenshot
   cannot be identified as day or night without the HUD, the grade is wrong.
4. **The dog is the light** — at night, Sir Pip and the campfire are the
   warmest, brightest things on screen; the eye should find the dog first.
   *Design test*: if the dog is not the brightest warm shape in a night frame,
   the grade is wrong.
5. **Every object shows a repair** — a damaged camp prop visibly changes state.
   One visible repair per prop; no health numbers on world objects.

**Recorded constraints** (from AD-CONCEPT-VISUAL)

- `light_map.gd` supports one mask colour with radial hole-punching. Coloured
  or directional moonlight is not available in the current renderer; it would
  be a separate story, not an assumed capability.
- Red is the **danger** channel. A second meaning (berries) must differ by shape
  or brightness, never by hue alone.

**Colour philosophy**: `palette.gd` is the single source of colour. Warm
gold/orange/ember against cool blue/purple/night, 1px ink outline, three-value
shading. No new palette families without a pillar-level reason.

---

## Next Steps

- [ ] `/art-bible` — required at standard because v1.6 has visual asset stories
- [ ] `/design-review design/gdd/game-concept.md`
- [ ] `/map-systems` — systems index
- [ ] `/design-system` — per-system GDDs (5 sections; formulas where numeric)
- [ ] `/create-architecture` — architecture doc and Required ADR list
- [ ] `/architecture-decision` — critical ADRs
- [ ] `/architecture-review` — TR registry and traceability
- [ ] `/gate-check` — stage gate before Production
- [ ] `/create-stories` — the seven v1.6 items
- [ ] `/dev-story` — night grading and ambient-lift spike first
