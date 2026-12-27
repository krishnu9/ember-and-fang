# Systems Index: Ember & Fang

> **Describes the earlier WASD game.** The main game is now the lantern version;
> its brief is `design/game-brief.md`.

> **Status**: Draft
> **Created**: 2026-11-10
> **Last Updated**: 2026-12-06
> **Source Concept**: design/gdd/game-concept.md; design/gdd/endless-mode-concept.md
> **Workflow tier**: `standard` — the index maps systems; per-system GDDs follow.

---

## Overview

Ember & Fang is a night-defence game with a day-economy loop. The player protects
a tent through five escalating nights. Sir Pip the dog is the light. The scope
needs 34 systems across five layers. Most of them exist: v1.1 through v1.5
shipped, and the suite runs 952 checks with 0 failures. So this index records a
build that works, plus the nine systems that the v1.6 visual pass will add or
rework. Six entries are new. Three entries are reworks of shipped systems.

The paragraphs below give one line per system, grouped by category. The
enumeration table is the authority for status and dependencies.

**Core and foundation.** 1 World Layout fixes the 960×540 canvas and the 480×270
simulation grid; every draw call reads it, so it is frozen. 2 Palette is the
single colour source and holds the mask RGB and the resource colours. 3 RNG
seeds the run and must stay deterministic for the test suite. 4 Game Data loads
the JSON tables for nights, towers, marks, Rowan orders and the merchant. 5 Event
Bus carries cross-system signals. 6 Input maps keys and pads to one command
stream. 7 Save persists a run to disk with an atomic write and a migration chain.
14 World & Nodes owns the terrain, the gathering nodes and the pad grid; it
depends only on 1 and 4.

**Gameplay.** 8 Phase Loop runs day, dusk, night, dawn and the terminal states.
9 Player Character is Sir Pip: movement, attack, health and knock-out. 10 Fang
Marks is the run-long modifier roster. 11 Enemy Behaviour covers the Widow and
the walking dead. 12 Waves builds each night's queue. 13 Tower Defence covers
placement, targeting and the repair-only night rule. 15 Camp covers the fire, the
tent, the braziers and the camp menu. 16 Cycle carries a checkpoint across
cycles. 17 Merchant generates daily offers and prices. 18 Sir Rowan is the idle
NPC who takes orders, and he also owns the held foreshadow eye pair that
`fx_view.gd` draws above the mask. 19 Tutorial teaches the first night without
text.

**Economy.** 17 sits here as well as in gameplay, because it owns the sink and
the faucet for berries and herbs.

**Presentation.** 20 Sprite Library & Art Builder bakes every procedural sprite
and currently draws them too. 21 World Renderer sorts the world by depth and
blits each actor. 22 Night Lighting builds the darkness mask and the light holes.
23 HUD draws the day, night, wave and resource readouts. 24 UI Theme holds the
panel and text primitives. 25 Particles spawns and simulates ambient and impact
motifs. 26 Audio plays the SFX bus.

**The v1.6 visual pass.** 27 Native-2× Prop Pipeline produces the prop art and
its anchors. 28 World Assembly & Vegetation populates the treeline and the
undergrowth. 29 Camp Art Set redraws the fire, tent and braziers. 30 Ground &
Decals lays the ground plane and the wear marks. 31 Combat Feedback routes hit,
damage and heal moments. 32 Atmosphere & Grading adds air, motes and vignette
above the mask, and owns the seven ambient eye pairs in the treeline — the
game's only narrative device.

**Meta.** 33 Diagnostics & Play Log writes the session record. 34 Balance Harness
runs the sweep that prices each mark.

**The endless mode (v1.8 candidate).** 35 Endless Mode Shell is the entry point
and the branch that bypasses the cycle rollover. 36 Endless Wave Generator
composes waves with no night cap **and its own difficulty curve** — the campaign
curve cannot be reused, because `enemy.gd:57` multiplies `hp_per_night^n` by
`hp_per_cycle^(cycle-1)`, which reaches ~17× base HP at night 20 and ~340× at
night 40. 37 Make Camp is the pause every five waves that replaces the day
phase. 38 Endless Cost Curves owns the rising dawn price and the rising
per-family tower price. 39 Endless Enemy Variant is the endless-only enemy that
punishes the dominant tower family — the only new content in the mode, and the
only thing that satisfies the endless concept's Pillar 4. 40 Wave Score & Record
owns the wave count as score and `best_wave`.

Endless is **not** a parallel game. It reuses 1–34 unchanged except for six
rework notes recorded against 7, 8, 12, 16, 23 and 34. Those six are **not** new
enumeration rows: the shipped systems stay one row each, and the rework is a note
on the existing row.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | World Layout | Core | MVP | Implemented | — | — |
| 2 | Palette | Core | MVP | Implemented | — | — |
| 3 | RNG | Core | MVP | Implemented | — | — |
| 4 | Game Data | Core | MVP | Implemented | — | — |
| 5 | Event Bus | Core | MVP | Implemented | — | — |
| 6 | Input | Core | MVP | Implemented | — | 8 |
| 7 | Save | Persistence | Alpha | Implemented | — | 4; as built also 9, 10, 13, 14, 15, 16, 17, 18 (inverted — see F1) |
| 8 | Phase Loop | Gameplay | MVP | Implemented | — | 4, 5 |
| 9 | Player Character | Gameplay | MVP | Implemented | — | 3, 6, 8, 11, 14, 25 |
| 10 | Fang Marks | Progression | Alpha | Implemented | — | 3, 4, 5 |
| 11 | Enemy Behaviour | Gameplay | MVP | Implemented | — | 3, 4, 8, 14 |
| 12 | Waves | Gameplay | MVP | Implemented | — | 4, 8, 11 |
| 13 | Tower Defence | Gameplay | MVP | Implemented | — | 4, 12, 14, 15 |
| 14 | World & Nodes | Core | MVP | Implemented | — | 1, 4 |
| 15 | Camp | Gameplay | MVP | Implemented | — | 4, 8, 14 |
| 16 | Cycle | Gameplay | Vertical Slice | Implemented | — | 7, 8, 15 |
| 17 | Merchant | Economy | Alpha | Implemented | — | 4, 10, 15, 16 |
| 18 | Sir Rowan | Gameplay | Alpha | Implemented | — | 4, 8, 14, 15, 17 |
| 19 | Tutorial | Gameplay | Alpha | Implemented | — | 6, 9, 13, 18, 23 |
| 20 | Sprite Library & Art Builder | Presentation | MVP | Implemented — Designed (pending review) | design/gdd/sprite-library.md | 2, 4 |
| 21 | World Renderer | Presentation | MVP | Implemented — Designed (pending review) | design/gdd/world-renderer.md | 1, 20 |
| 22 | Night Lighting | Presentation | Alpha | Implemented — reworked in Full Vision | — | 2, 8, 21 |
| 23 | HUD | UI | Vertical Slice | Implemented | — | 2, 4, 8, 24 |
| 24 | UI Theme | UI | Vertical Slice | Implemented | — | 2 |
| 25 | Particles | Presentation | Vertical Slice | Implemented | — | 3, 20 |
| 26 | Audio | Audio | Alpha | Implemented | — | 4, 5 |
| 27 | Native-2× Prop Pipeline | Presentation | Full Vision | Not Started | — | 20 |
| 28 | World Assembly & Vegetation | Presentation | Full Vision | Not Started | — | 20, 21, 27, 30 |
| 29 | Camp Art Set | Presentation | Full Vision | Not Started | — | 14, 15, 20, 27 |
| 30 | Ground & Decals | Presentation | Full Vision | Not Started | — | 20, 21, 27 |
| 31 | Combat Feedback | Presentation | Full Vision | Not Started | — | 9, 11, 25 |
| 32 | Atmosphere & Grading | Presentation | Full Vision | Not Started | — | 2, 20, 22, 23, 25 |
| 33 | Diagnostics & Play Log | Meta | Vertical Slice | Implemented | — | 4, 5, 8 |
| 34 | Balance Harness | Meta | Alpha | Implemented | — | 4, 8, 11, 12, 13 |
| 35 | Endless Mode Shell | Core | Endless (v1.8) — MVP | In Progress | design/gdd/endless-mode-concept.md | 4, 5, 8, 16 |
| 36 | Endless Wave Generator | Gameplay | Endless (v1.8) — MVP | Implemented | design/gdd/endless-mode-concept.md | 4, 11, 12, 35 |
| 37 | Make Camp | Gameplay | Endless (v1.8) — MVP | Implemented | design/gdd/endless-mode-concept.md | 4, 8, 10, 13, 15, 35, 36 |
| 38 | Endless Cost Curves | Economy | Endless (v1.8) — Full | Not Started | design/gdd/endless-mode-concept.md | 4, 13, 17, 37 |
| 39 | Endless Enemy Variant | Gameplay | Endless (v1.8) — Full | Not Started | design/gdd/endless-mode-concept.md | 3, 4, 11, 36 |
| 40 | Wave Score & Record | Meta | Endless (v1.8) — MVP | Implemented | design/gdd/endless-mode-concept.md | 4, 7, 23, 35, 36 |

**Rework notes on shipped rows (endless mode).** These six rows are unchanged as
systems; the note records what endless requires of them. No new enumeration row
is created for a rework.

- **7 Save** — needs a second run slot (an endless run must not overwrite a
  campaign run) and a `best_wave` record separate from `best`. Today
  `save_game.gd:5` has one `RUN_PATH` and `save_game.gd:14` one `best`.
  **Correction: the save schema is at `VERSION := 6` (`save_game.gd:10`), not
  v5.** The F1 note below and `game-concept.md` both say v5; v6 gave towers one
  canonical persistent row including `maxHp`. An endless slot is a v7 branch or
  a separate file — a decision for 7's GDD, not this index.
- **8 Phase Loop** — endless has no day, dusk or dawn cycle. Make Camp is a new
  substate, not a reuse of `phase = "day"`. **Two suppressions are required and
  are the concrete form of "nothing you lose returns":** the +22 tent HP at dawn
  (`game.gd:1088`) and the full tent refill at cycle start (`game.gd:1297`) must
  both be bypassed in endless. This is the same class of bypass as 16's.
- **12 Waves** — must branch to 36 without altering campaign nights 1–5. Today
  `build_waves(n, cycle)` (`waves.gd:29`) returns the same three waves every
  night with counts scaled by `base + per_night*n`; the boss arrives via
  `every: 5`. The scaling already extends indefinitely, so the gap is **not**
  wave count — it is that no new wave *shape* exists past night 5. That gap is
  36's and 39's job, and it is why the endless concept's Pillar 4 cannot be met
  by the generator alone.
- **16 Cycle** — must be **bypassable, not modified.** `_begin_new_cycle()`
  (`game.gd:1280`) salvages towers at half price and resets marks; endless needs
  neither. The shipped rollover stays byte-identical so the campaign balance
  suite keeps its meaning.
- **23 HUD** — the wave counter becomes the brightest UI element at night, per
  the endless concept's Visual Identity Anchor. A mode-conditional HUD element,
  not a new HUD.
- **34 Balance Harness** — needs an endless sweep. The campaign sweep cannot
  validate an unbounded curve, and the endless concept's MVP requires proof that
  the first 20 waves have no dead stretch.

---

## Categories

| Category | Description | Typical Systems |
|----------|-------------|-----------------|
| **Core** | Foundation systems everything depends on | World layout, palette, RNG, game data, event bus, input, world and nodes |
| **Gameplay** | The systems that make the game fun | Phase loop, player, enemies, waves, towers, camp, cycle, Rowan, tutorial |
| **Progression** | How the player grows over time | Fang Marks |
| **Economy** | Resource creation and consumption | Merchant |
| **Persistence** | Save state and continuity | Save |
| **UI** | Player-facing information displays | HUD, UI theme |
| **Audio** | Sound and music systems | Audio |
| **Presentation** | Rendering and feedback | Sprite library, world renderer, night lighting, particles, and the six v1.6 systems |
| **Meta** | Systems outside the core game loop | Diagnostics, balance harness |
| **Endless (v1.8)** | Systems that exist only inside The Long Night mode | Endless Mode Shell, Endless Wave Generator, Make Camp, Endless Cost Curves, Endless Enemy Variant, Wave Score & Record |

Two categories from the template do not apply. There is no **Narrative** system:
the game tells its story through art and the eyes in the treeline. There is no
separate **Progression** UI: Fang Marks draws its own tray inside the HUD.

**Endless (v1.8) is a mode-scoped category, not a layer.** Its six systems span
Core, Gameplay, Economy and Meta. The *category* records that they exist only in
the endless mode; the *layer* is recorded in the Dependency Map and the design
order. A reader must not infer from the category that these six are optional —
without 35, 36, 37 and 40 the mode does not exist.

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Required for the core loop to function. Without these, you can't test "is this fun?" | First playable prototype | Design FIRST |
| **Vertical Slice** | Required for one complete, polished area. Demonstrates the full experience. | Vertical slice / demo | Design SECOND |
| **Alpha** | All features present in rough form. Complete mechanical scope, placeholder content OK. | Alpha milestone | Design THIRD |
| **Full Vision** | Polish, edge cases, nice-to-haves, and content-complete features. | Beta / Release | Design as needed |
| **Endless (v1.8)** | The Long Night mode. Two sub-tiers: **MVP** (35, 36, 37, 40 — the mode exists and is scored) and **Full** (38, 39 — the mode escalates by new problems and rising costs). | v1.8 candidate, sequenced **after** the v1.6 art band | Design after the nine v1.6 rows |

> **Creative Director Note** (Full Vision): Presentation is what this game needs
> next. The core fantasy is **unexpressed, not under-implemented** — D1 puts the
> dog at `0.72` against the fire's `0.98`, and D2 gives the fire `ember`, the
> dog's own value, so the concept's own design test fails in the shipped build.
> Pillars 1 and 3 are legibility pillars, and presentation delivers legibility.
> The anti-pillars forbid the obvious gameplay additions: no meta-progression,
> no crafting, no rarity, no second NPC, no tower modifiers. **Track this tier as
> pillar-1 remediation, not polish.** A polish label lets the cut ladder remove
> it. One correction to the tier's framing: **31 Combat Feedback is not
> presentation only.** It is the feedback arm of the moment-to-moment loop the
> concept names — hit flash, knockback, particles, sound. Hold 31 to a
> failure-attribution test, not a beauty test.

> **Creative Director Note** (MVP, Alpha): **MVP tests the defence half of the
> pitch only.** It delivers pillars 1 and 2, plus the cycle-1 half of pillar 4.
> The second half of the pitch — "every dawn chooses what kind of weapon his body
> becomes" — needs **10 Fang Marks (Alpha)** and **16 Cycle (Vertical Slice)**.
> So pillar 3, the expression pillar, is not testable at MVP. This is shipped
> history, not a defect; it is recorded so a reader does not mistake MVP for the
> full fantasy.

**These tiers describe shipped history, not future work.** v1.1 through v1.5
shipped, so MVP, Vertical Slice and Alpha record what already exists and passes
the suite. The live tier is Full Vision, which holds six new systems plus three
reworks of shipped ones.

**The live tier is still Full Vision (v1.6), not Endless.** The user decided on
2026-12-06 to sequence the endless mode **after** the nine v1.6 design rows. The
six endless systems are recorded now so the index is complete, but no endless
GDD should be authored before the v1.6 band closes. Endless is a v1.8 candidate
competing for the same weeks as v1.6; that contention is a scheduling decision
the user owns, and this index does not resolve it.

**Why the four MVP-endless systems sit where they do.** 36 Endless Wave
Generator is MVP because it is the mode's core loop — without waves there is no
night, and the 30-second loop has nothing to act on. 37 Make Camp is MVP because
the endless concept's Pillar 2 makes the pause the mode's only decision point;
without it the night has no rhythm and no build growth, so the pillar cannot be
tested. 40 Wave Score & Record is MVP because Pillar 3 makes the wave count the
entire reward — an endless mode with no record is a night with no goal. 35
Endless Mode Shell is MVP because it is the branch the other three run inside;
it is foundation, not a feature. 38 and 39 are Full because the mode is already
endless, scored and decision-bearing without them; they add depth, not
existence.

The one contested placement: 20, 21 and 22 sit in MVP by history, yet art bible
divergence D1 lives inside 22. The dog is revealed at `0.72` while the fire is at
`0.98`, so Section 3 of the art bible cannot be painted until 22 is reworked.

> **TD-SYSTEM-BOUNDARY: CONCERNS** (2026-11-10)
>
> The layer skeleton is sound and the declared cycle has a correct resolution.
> Eleven findings were raised; six would redraw boundaries. The user reviewed
> them and chose to keep all 34 boundaries as approved, recording the findings
> here instead of re-cutting. Every claim below was checked against the code.
>
> - **F1 (HIGH) — 7 Save is an inverted dependency.** `save_game.gd:71–94`
>   builds its payload from `game.cycle`, `game.marks`, `game.merchant_*`,
>   `game.rowan.*`, `game.dog.*` and `game.world.pads[].tower`. `game.gd` calls
>   `save_run(self)` at `:242, :1111, :1163, :1187, :1259, :1348, :1449` and
>   `load_run()` at `:1456`. `SaveGame` also persists `"checkpoint"` at `:77`,
>   which is 16's state. The index lists 7 in Core, so the edge reads
>   `7 → everything`. **Resolution for 7's GDD**: 7 owns the envelope only —
>   version constant, atomic write at `:125`, migration chain at `:154` — plus a
>   slice registry. Each feature system registers `capture()`/`restore()`.
>   System 7 must never name a `Game` field. Checkpoint and rewind move to 16.
> - **F2 (HIGH) — 23, 25 and 31 are fused.** `fx_view.gd` is one ~670-line draw
>   node that draws particles, the eyes, the tutorial marker, the HUD, the mark
>   tray, five menus, the title, both end screens, pause, the cursor and the
>   scanlines. The menu models live in `game.gd:1975–2360`. `dog.gd` calls
>   `Particles.spawn_particles` at ~15 sites, so the edge is `9 → 25` with no 31.
>   **Resolution**: 23 owns the HUD, the shared screens and the widget
>   primitives; each feature owns its own menu model and view.
> - **F3 (HIGH) — 27 is a milestone, not a runtime system.** A pipeline does not
>   depend on the y-sorter; it constrains it. **Resolution**: 20 absorbs 27's
>   runtime half (registry, anchors, ground/prop split, prop RNG stream). 27
>   keeps the build-time tooling spec and the fidelity contract only.
> - **F4 (MEDIUM) — 28, 29 and 30 are asset families.** They deliver textures,
>   anchors and draw calls through one pipeline. **Resolution**: one shared
>   contract in 20; the three stay as story batches with retained evidence.
>   Note that 29's dependency on 14 covers node states and drops.
> - **F5 (MEDIUM) — 32 is not a new leaf.** Ambient motes already live in
>   `Particles.spawn_ambient` (`particles.gd:118`). The vignette is
>   `bake_vignette` (`art_builder.gd:636`), drawn only on the title and end
>   screens at `fx_view.gd:594, :624`. M6's contact shadows and mist have no
>   owner. **Resolution**: 32 takes the motes from 25 and the vignette from
>   23/20, and depends on 20, 22, 23 and 25.
> - **F6 (MEDIUM) — two writers of the night grade.** 22 and 32 both claim
>   "grading". **Resolution**: **22 is the sole mask writer** — coverage, hole
>   radius and intensity, darkness level, per-phase RGB. **32 may draw above the
>   mask but may never write mask state.** The art bible states the mask RGB is
>   fixed; M1 parameterises it, so that premise goes stale at M1.
> - **F7 (MEDIUM) — the eyes are unowned.** `light_view.gd:62–73` draws seven
>   ambient pairs. `fx_view.gd:70–88` draws the held foreshadow pair above the
>   mask. **Resolution**: the seven ambient pairs belong to 32; the held pair
>   belongs to 18, which owns the narrative foreshadowing.
> - **F8 (MEDIUM) — 25 and 10 bypass 3 RNG.** `particles.gd:20–30` and `:118–140`
>   use global `randf()`/`randi()`. `fang_marks.gd:157, :175` builds its own
>   `RandomNumberGenerator` and its own `seed_for`. The concept requires a
>   deterministic suite, so the edges `25 → 3` and `10 → 3` are now recorded.
> - **F9 (MEDIUM) — corrected edges.** `17 → 10` added (the merchant sells
>   marks). `18` reduced to `4, 8, 14, 15, 17` — `rowan.gd` has zero enemy
>   coupling. `19` gains `18` and `23`. `29` gains `14`. `32` gains `20, 23, 25`.
> - **F10 (LOW) — 20 is a God-object candidate.** `art_builder.gd` is 959 lines:
>   `draw_*` at 38–542 is arguably 21's, and `bake_*` at 618–958 plus the world
>   background bake is 20's. The v1.6 work should finish the split.
> - **F11 (LOW) — `Game` is an undeclared shared-state hub.** `game.gd` is 79 KB
>   and holds fields for 9, 11, 13, 14, 15, 16, 17, 18, 19, 23 and 7.
>   **Resolution**: every GDD carries an explicit "owned state" list, and no two
>   systems own the same field. This is the cheapest guard available.

> **PR-SCOPE: OPTIMISTIC** (2026-11-10)
>
> The eight milestone rows in `game-concept.md` sum to 37.5–47 working days, so
> the stated 8–10 week band is arithmetically honest. The omissions are the
> issue. The producer's assessment: **12–15 weeks** to ship the nine systems,
> **16–19 weeks** end to end with design, docs and stories.
>
> - The band prices three reworks as spikes. System 20 alone is an architectural
>   extraction against 952 checks (+5–8 days). System 21 (+3–4 days) changes one
>   sort key and retires the `_blit_scaled` path. System 22 (+2–3 days) rebuilds
>   14,400 pixels per frame in GDScript and needs multi-colour moonlight, which
>   the concept records as unsupported.
> - **D1–D8 is hidden scope.** No milestone row names it. D1 and D3 sit in
>   `light_view.gd:31–34`; D2 and D4 sit in `art_builder.gd`; D5 and D6 are label
>   colours in `fx_view.gd`. Budget 4–7 days, plus the D8 decision.
> - The band excludes the nine GDDs, this architecture doc, the ADRs, the TR
>   registry, the story split and buffer. The cut ladder recovers ~9.5 days; the
>   rework premium alone is 10–15.
> - **Structural warning**: the cut ladder's last rung sits inside M2, and M2 is
>   marked never-cut. Under pressure the only remaining move is shipping mixed
>   fidelity, which M7 forbids. Decide that now, not at M7.
>
> **User decision 2026-11-10: decline the adjustments; keep the figures.** The
> rationale is that every M2–M6 exit is a shippable build, so a slip degrades the
> art pass rather than breaking the game. The cut ladder stays scope reduction,
> not buffer.

---

## Dependency Map

### Foundation Layer (no dependencies)

1. **World Layout** — fixes the 960×540 canvas and the 480×270 grid. Fourteen
   systems read it. It is frozen; a change here propagates everywhere.
2. **Palette** — the single colour source. Owns the mask RGB `#090A1C` and the
   four resource colours.
3. **RNG** — seeds the run. Must stay deterministic for the suite.
4. **Game Data** — loads the JSON tables. Twenty-two systems read from it.
5. **Event Bus** — carries cross-system signals without direct coupling.

### Core Layer (depends on foundation)

1. **Input** — depends on: 8.
2. **Save** — depends on: 4, and as built on 9, 10, 13, 14, 15, 16, 17, 18.
   The inversion is F1 above.
3. **Phase Loop** — depends on: 4, 5.
4. **Player Character** — depends on: 3, 6, 8, 11, 14, 25.
5. **Fang Marks** — depends on: 3, 4, 5.
6. **Enemy Behaviour** — depends on: 3, 4, 8, 14.
7. **World & Nodes** — depends on: 1, 4.

### Feature Layer (depends on core)

1. **Waves** — depends on: 4, 8, 11.
2. **Tower Defence** — depends on: 4, 12, 14, 15.
3. **Camp** — depends on: 4, 8, 14.
4. **Cycle** — depends on: 7, 8, 15.
5. **Merchant** — depends on: 4, 10, 15, 16.
6. **Sir Rowan** — depends on: 4, 8, 14, 15, 17.
7. **Tutorial** — depends on: 6, 9, 13, 18, 23.

### Presentation Layer (depends on features)

1. **Sprite Library & Art Builder** — depends on: 2, 4.
2. **World Renderer** — depends on: 1, 20.
3. **Night Lighting** — depends on: 2, 8, 21.
4. **HUD** — depends on: 2, 4, 8, 24.
5. **UI Theme** — depends on: 2.
6. **Particles** — depends on: 3, 20.
7. **Audio** — depends on: 4, 5.
8. **Native-2× Prop Pipeline** — depends on: 20. Per F3 this edge is inverted
   in reality: the pipeline constrains 20 and 21.
9. **Ground & Decals** — depends on: 20, 21, 27.
10. **World Assembly & Vegetation** — depends on: 20, 21, 27, 30.
11. **Camp Art Set** — depends on: 14, 15, 20, 27.
12. **Combat Feedback** — depends on: 9, 11, 25.
13. **Atmosphere & Grading** — depends on: 2, 20, 22, 23, 25.

### Polish Layer (depends on everything)

1. **Diagnostics & Play Log** — depends on: 4, 5, 8.
2. **Balance Harness** — depends on: 4, 8, 11, 12, 13.

### Endless Mode Layer (mode-scoped; depends on shipped systems)

These six exist only inside The Long Night. They are layered *after* the shipped
systems and never modify them; where a shipped system must behave differently in
endless, the difference is a bypass branch owned by 35, recorded as a rework note
in the enumeration.

1. **Endless Mode Shell (35)** — depends on: 4, 5, 8, 16. Owns the mode entry
   point and the branch that bypasses `_begin_new_cycle()` and the two tent
   refills. **Foundation for the mode**: 36, 37 and 40 all run inside it.
2. **Endless Wave Generator (36)** — depends on: 4, 11, 12, 35. Owns wave
   composition past night 5 **and the endless difficulty curve**.
3. **Make Camp (37)** — depends on: 4, 8, 10, 13, 15, 35, 36. Owns the paid
   pause: repair plus one pick.
4. **Endless Cost Curves (38)** — depends on: 4, 13, 17, 37. Owns the dawn price
   and the per-family tower price formulas.
5. **Endless Enemy Variant (39)** — depends on: 3, 4, 11, 36. Owns the
   endless-only enemy and its counter-tower behaviour.
6. **Wave Score & Record (40)** — depends on: 4, 7, 23, 35, 36. Owns the wave
   count as score, the death screen and `best_wave`.

### Bottlenecks and leaves (endless mode)

- **Mode bottleneck: 36 Endless Wave Generator.** Five of the six endless
  systems depend on it directly or through 37, and it carries the mode's highest
  risk — an unbounded curve with no dead or unwinnable stretch. Design it first
  within the endless tier, with its sweep.
- **Mode leaves**: 38 Endless Cost Curves, 39 Endless Enemy Variant and 40 Wave
  Score & Record have no endless dependents. 38 and 39 are the Full sub-tier and
  the natural cut candidates if the v1.8 band slips; **40 is not cuttable**
  despite being a leaf, because the endless concept's Pillar 3 makes the number
  the game.
- **No new circular dependencies.** The 16 Cycle bypass is a one-way branch
  owned by 35, so `35 → 16` with nothing returning. 40 reads 7 Save's record
  rather than 7 reading 40, which respects the F1 slice-registry rule: 7 owns
  the envelope and names no feature field.
- **Name collision to resolve before 37's GDD**: `game.gd:618` already uses
  `"ember"` as a **particle type** drawing `Palette.C["ember"]`. The endless
  concept's "spent ember" safety net would collide with it. Rename one of them
  in the GDD; do not let both mean something at once.

### Bottlenecks and leaves

- **Bottlenecks**: 1 World Layout (14 dependents, frozen), 4 Game Data (22
  dependents), 20 Sprite Library (10 dependents). The v1.6 chokepoint is 20.
- **Leaves** (no dependents): 19 Tutorial, 26 Audio, 33 Diagnostics, 34 Balance
  Harness.
  32 Atmosphere & Grading is **not** a leaf. It owns the seven ambient eye pairs
  in the treeline, which are the game's only narrative device. A leaf with no
  dependents is the cut-first profile; the eyes make 32 a deliverable, so the
  index does not list it as a leaf.

---

## Recommended Design Order

The first nine rows are the live work. Rows 10 onward are implemented systems; a
GDD is needed there only where a change lands or where the gate requires
reverse-documentation.

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | 20 Sprite Library & Art Builder | Full Vision (rework) | Presentation | technical-artist, godot-specialist | L |
| 1= | 22 Night Lighting (D1) | Full Vision (rework) | Presentation | godot-shader-specialist | L |
| 3 | 27 Native-2× Prop Pipeline | Full Vision | Presentation | technical-artist | M |
| 4 | 30 Ground & Decals | Full Vision | Presentation | technical-artist, art-director | M |
| 5 | 21 World Renderer | Full Vision (rework) | Presentation | godot-specialist, technical-artist | L |
| 6 | 28 World Assembly & Vegetation | Full Vision | Presentation | art-director, level-designer | L |
| 7 | 29 Camp Art Set | Full Vision | Presentation | art-director, technical-artist | M |
| 8 | 31 Combat Feedback | Full Vision | Presentation | godot-specialist, sound-designer | M |
| 9 | 32 Atmosphere & Grading | Full Vision | Presentation | godot-shader-specialist | M |
| 10 | 1 World Layout | MVP | Foundation | godot-specialist | S |
| 11 | 2 Palette | MVP | Foundation | technical-artist | S |
| 12 | 3 RNG | MVP | Foundation | gameplay-programmer | S |
| 13 | 4 Game Data | MVP | Foundation | gameplay-programmer | M |
| 14 | 5 Event Bus | MVP | Foundation | godot-gdscript-specialist | S |
| 15 | 14 World & Nodes | MVP | Core | level-designer, gameplay-programmer | L |
| 16 | 8 Phase Loop | MVP | Core | gameplay-programmer | M |
| 17 | 11 Enemy Behaviour | MVP | Core | ai-programmer | L |
| 18 | 6 Input | MVP | Core | godot-specialist | S |
| 19 | 9 Player Character | MVP | Core | gameplay-programmer | L |
| 20 | 10 Fang Marks | Alpha | Core | systems-designer, gameplay-programmer | L |
| 21 | 12 Waves | MVP | Feature | systems-designer | M |
| 22 | 15 Camp | MVP | Feature | gameplay-programmer | M |
| 23 | 13 Tower Defence | MVP | Feature | systems-designer, gameplay-programmer | L |
| 24 | 16 Cycle | Vertical Slice | Feature | systems-designer | M |
| 25 | 17 Merchant | Alpha | Feature | economy-designer | M |
| 26 | 18 Sir Rowan | Alpha | Feature | ai-programmer | M |
| 27 | 24 UI Theme | Vertical Slice | Presentation | ui-programmer | S |
| 28 | 23 HUD | Vertical Slice | Presentation | ui-programmer | M |
| 29 | 25 Particles | Vertical Slice | Presentation | technical-artist | M |
| 30 | 26 Audio | Alpha | Presentation | sound-designer | M |
| 31 | 7 Save | Alpha | Core | security-engineer, gameplay-programmer | M |
| 32 | 19 Tutorial | Alpha | Feature | ux-designer, ui-programmer | M |
| 33 | 33 Diagnostics & Play Log | Vertical Slice | Polish | analytics-engineer | S |
| 34 | 34 Balance Harness | Alpha | Polish | qa-lead, economy-designer | M |

**Endless mode (v1.8) — authored after row 9, never before.** The user chose to
sequence endless after the nine v1.6 rows on 2026-12-06. Within the tier, the
order follows the dependency sort: 35 is the shell the rest run inside, 36 is the
bottleneck and the highest risk, and 40 is scored the moment 36 produces waves.

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 35 | 35 Endless Mode Shell | Endless MVP | Endless | gameplay-programmer | S |
| 36 | 36 Endless Wave Generator | Endless MVP | Endless | systems-designer, gameplay-programmer | L |
| 37 | 37 Make Camp | Endless MVP | Endless | systems-designer, ui-programmer | M |
| 40 | 40 Wave Score & Record | Endless MVP | Endless | ui-programmer, gameplay-programmer | S |
| 38 | 38 Endless Cost Curves | Endless Full | Endless | economy-designer | M |
| 39 | 39 Endless Enemy Variant | Endless Full | Endless | ai-programmer, systems-designer | M |

Effort: S = 1 session, M = 2–3 sessions, L = 4+ sessions. A session is one
focused design conversation that produces a complete GDD.

**Why 20 and 22 share row 1.** System 20 must split before any art work can
land, because it is the chokepoint 27–32 all build on. System 22 carries D1, the
divergence that makes the concept's own design test fail. The concept makes the
night grade M1 and marks it never-cut. Holding 22 until row 5 would ship four
systems before the dog becomes the light. The two are independent, so they run
in parallel rather than in sequence.

---

## Circular Dependencies

Two cycles exist. One was declared in the enumeration; the other was found by the
dependency gate.

1. **10 Fang Marks ↔ 17 Merchant** — the merchant sells marks, and the mark
   roster carries the offer table. **Resolution**: 10 owns the mark definitions
   and their effects; 17 owns offer generation, pricing and the daily cap through
   `data/merchant.json`. The edge then runs one way, `17 → 10`. **The move must
   still happen**: `merchant_offers`, `OFFERS` and `_shuffle` live inside
   `fang_marks.gd:165–200` today, and that placement *is* the cycle. `seed_for`
   moves to 3. The data split already supports it: `merchant.json` holds
   `offer_count`, `max_purchases_per_day`, `mark_prices` and `trades`; and
   `fang_marks.json` holds the roster, families and effect params. 10 must not
   grow price fields.
   **Named risk**: moving `seed_for` to 3 and changing the offer draw order can
   break determinism against the 952-check suite. Fix the draw order as a
   recorded constant before the move, and re-run the suite on the moved commit.
   The boundary must also not drift into rerolls, rarity or selling — the
   anti-pillars forbid all three.

2. **7 Save ↔ 9, 10, 13, 14, 15, 16, 17, 18** — the persistence layer reads the
   state of every feature system, which inverts the layer order. **Resolution**:
   the slice registry described in F1. Each feature system registers its own
   `capture()`/`restore()`; 7 names no field of its own.
   **Ownership note**: pillar 4's mechanism is **16 Cycle, not 7 Save**. The
   rewind and the checkpoint belong to 16. 7 is the envelope that writes them to
   disk. Do not let a reader take 7 as the pillar-4 system.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| 20 Sprite Library & Art Builder | Technical / Scope | 959 lines that bake assets, draw them and bake the world background. Splitting it is an extraction against 952 passing checks. | Land system 20 first as a pure refactor with the suite green before any art changes. |
| 22 Night Lighting | Technical | `light_map.gd` rebuilds a 160×90 mask with a per-pixel GDScript loop every frame and copies the whole buffer. D1 also lives here. | Measure the frame cost before M1. Keep one CPU pass, never two. |
| 21 World Renderer | Technical | One sort key (`y` only, `world_view.gd:62`) must become `(y, rank, x, id)`, and the `_blit_scaled` path retires with the native-2× swap. | Ship the sort change as its own story with a retained screenshot. |
| 27 Native-2× Prop Pipeline | Scope | The pipeline assumption is unproven. The Aseprite tooling may not scale to the volume M2 needs. | M1b is the spike. Do not start M2 before it exits clean. |
| 7 Save | Design | Inverted dependency. A GDD written against the current name will absorb checkpoint and rewind. | Write the slice contract first; 7 names no `Game` field. |
| 31 Combat Feedback | Design | No seam exists today — `dog.gd` calls `Particles` directly at ~15 sites. | Route those calls through 31 as its first story. |
| 32 Atmosphere & Grading | Design | Duplicate grading claim with 22, and a second per-frame full-screen CPU job would double the frame cost. | 22 is the sole mask writer. 32 draws above the mask, never writes it. |
| D8 victory state | Design | **Orphaned debug surface, not a live contradiction.** `phase = "win"` is set in exactly one place — `debug.gd:164`, the debug launcher. The normal loop never reaches it: `game.gd:1075–1076` sets `victoryPending`/`cycle_pending` when a cycle's last night clears, and `finish_dawn()` at `:1219–1222` calls `_begin_new_cycle()` instead. The screen itself exists at `fx_view.gd:631–632`, and `darkness()` returns `0.1` for the phase at `:2476–2477`. | **Owner: 8 Phase Loop.** The concept's no-victory rule is already honoured by the loop. Decide one of two ways: delete the orphaned screen, or keep it as a cycle-complete interstitial. Do not leave it as unreachable code that a later reader takes for a live feature. |
| 36 Endless Wave Generator | Design / Technical | **Highest risk in the endless mode.** It must own a difficulty curve that is neither trivial nor impossible over an unbounded range, and the campaign curve is unusable: `enemy.gd:57` computes `hp_per_night^n × hp_per_cycle^(cycle-1)`, which is ~17× base HP at night 20 and ~340× at night 40. `data/waves.json` holds only **3 waves**, replayed every night with scaled counts, so there is no new wave *shape* past night 5 — the endless concept's Pillar 4 ("escalation by new problems") cannot be met by count scaling alone. | The sweep is not optional: the endless MVP requires proof that the first 20 waves have no dead stretch. Design 36 with its harness sweep, and treat 39 as the Pillar 4 deliverable rather than expecting 36 to carry it. |
| 35 Endless Mode Shell | Technical | The bypass must not edit shipped cycle code. `_begin_new_cycle()` (`game.gd:1280`) salvages towers at half price and resets marks; `game.gd:1088` heals the tent +22 every dawn and `game.gd:1297` refills it to full at cycle start. All three must be suppressed in endless, or "nothing you lose returns" is false. | 35 owns a branch, not a modification. The shipped rollover stays byte-identical so the campaign balance suite keeps its meaning. Prove it with the campaign suite green after the branch lands. |
| 37 Make Camp | Design | The pause must read as a decision, not a rest (endless Pillar 2). A pause that can be skipped without loss fails the pillar. It also replaces the day phase, which removes the shipped game's two-clock economy (main concept Pillar 2) — the pillar most strained by the mode. | Playtest the every-2-waves cadence. Berries must still heal *and* buy at Make Camp so the second clock survives in miniature; if they do only one, the pillar has been broken, not strained. |
| 7 Save (endless slot) | Technical | One `RUN_PATH` (`save_game.gd:5`) and one `best` (`:14`) today, at `VERSION := 6` (`:10`). An endless run must not overwrite a campaign run, and `best_wave` must not be confused with `best` night. | Decide in 7's GDD: a v7 schema branch, or a separate endless file. A separate file is the lower-risk choice for a weeks-scale build. |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 40 |
| Systems implemented | 28 |
| Systems not started | 12 |
| Design docs started | 2 |
| Design docs reviewed | 0 |
| Design docs approved | 0 |
| MVP systems designed | 1/15 |
| Vertical Slice systems designed | 0/5 |
| Alpha systems designed | 0/8 |
| Full Vision systems designed | 0/6 |
| Endless (v1.8) systems designed | 0/6 |

**Corrections to this tracker (2026-12-06).** Two counts were wrong before this
update. "Design docs started" read 1, but two GDDs exist and are named in the
enumeration: `design/gdd/sprite-library.md` (20) and
`design/gdd/world-renderer.md` (21) — both listed as "Implemented — Designed
(pending review)", so the count is 2 and "reviewed" stays 0. "Total systems"
read 34; the six endless systems bring it to 40, and "not started" rises from 6
to 12. The endless concept document is recorded as the design doc for 35–40
because it is the mode's authoritative source, but it is a *concept*, not six
per-system GDDs — so "Endless systems designed" is 0/6 until `/design-system`
authors them.

---

## Next Steps

- [x] Review and approve this systems enumeration
- [x] Run the TD-SYSTEM-BOUNDARY gate — CONCERNS recorded above
- [x] Run the PR-SCOPE gate — OPTIMISTIC, adjustments declined
- [x] Run the CD-SYSTEMS gate — CONCERNS accepted, six fixes applied
- [ ] Run `/create-architecture` — the v1.6 renderer and asset-pipeline blueprint
- [ ] Design the nine Full Vision systems in the order above
- [ ] Run `/design-review` on each completed GDD
- [ ] Resolve D8 under system 8 before the art band starts
- [ ] After the v1.6 band: `/design-system 35-endless-mode-shell`, then
  `36-endless-wave-generator` (with its sweep), then `37-make-camp` and
  `40-wave-score-record`
- [ ] Resolve the `"ember"` name collision (particle type vs spent safety net)
  before 37's GDD
- [ ] Decide the endless save slot shape (v7 branch vs separate file) in 7's GDD
