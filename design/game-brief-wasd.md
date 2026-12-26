---
status: scoped
source: scripts/core; v1.1–v1.6 complete on origin/main at adf42ed; v1.7 retune in progress
date: 2026-12-06
commit: adf42ed
milestone: v1.7
---

# Game Brief: Ember & Fang (the earlier WASD game)

> **v1.7 scope added 2026-12-06.** v1.1 (the five-night campaign), v1.2
> (cycles), v1.3 (Fang Marks), v1.4 (merchant and free slots), v1.5
> (refinement) and v1.6 (visual pass) are complete on `origin/main` at
> `adf42ed`. v1.7 carries occupied defenses across a cycle and targets a
> data-only retune of the late curve under that persistence. No new content.
> The sections below describe the current milestone plus the shipped history.
> Actor, tower, prop and ground art comes from the committed Aseprite set in
> `assets/sprites`; generated runtime art remains the fallback.

**One-sentence pitch:** A small dog knight guards his sleeping human's camp by
night, while the human works it by day, against escalating spider waves.

**The hook:** every dawn, Sir Pip chooses what kind of weapon his own body
becomes.

## Core loop
- **Day** — gather wood, stone, berries and herbs, place build spots where you
  want them, spend resources on towers or at the tent's merchant, and give Sir
  Rowan his order for the day.
- **Night** — survive three waves while Sir Rowan sleeps; repairs only — no
  building, upgrading, camp work or gathering between waves. The night's dead
  drop supplies that make those repairs possible.
- **Dawn** — collect salvage, nodes regrow, the next night starts harder.
  Upgrading is a choice made at the merchant, never a modal.
- **Cycle** — night 5 ends a five-night cycle. The camp keeps its dog upgrades,
  build slots, tent/fire tiers and every occupied tower exactly as built.
  Empty pad scaffolding and per-frame timers clear; nothing is auto-salvaged.
  Resources reset to the starting stock plus a capped dawn cache, and the next
  cycle starts at night 1 with heavier enemies. Marks reset at the rollover;
  the Widow's signature is the only mark that carries.

## Player goal & fail state
- **Goal:** survive as many cycles as possible. Each cycle is harder.
- **Fail:** tent HP reaches 0. From cycle 2 the run rewinds to that cycle's dawn
  checkpoint; losing the tent before a checkpoint exists (cycle 1) ends the run.
  A rewind restores the cycle's economy but keeps the marks earned this cycle.
  Player KO is recoverable — 8s down, respawn at the tent with 55% HP and 2.4s
  invulnerability.

## MVP — v1.1 scope (complete)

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

## MVP — v1.2 scope (complete)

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

## MVP — v1.3 scope (complete)

1. **Fang Mark pool** — 12 marks in `data/fang_marks.json`: nine family marks
   plus three Widow signatures. Bite: Cinder Fang (burn), Wide Fang (cleave),
   Red Tooth (lifesteal). Dash: Thorncoat (thorns), Echo Step (echo),
   Silk-Sever (web-sever). Survival: Guard, Regrow, Scavenge. Each declares id,
   name, family, one verb, stack rule and max stacks; the loader validates
   family and effect enums, unique ids and that every effect has a handler. No
   rarity field.
2. **Dawn draft** — after each night clear, offer 3 seeded marks and take 1;
   stackables repeat to their cap, uniques leave the pool; one reroll per cycle;
   pool exhaustion falls back to stackables, then a defined no-mark option. A
   dedicated RNG is seeded from `hash([world_seed, cycle, day, reroll_count])`,
   and the resolved offer ids are saved rather than re-derived.
3. **Cycle lifetime and the Widow's signature** — marks reset when a cycle
   completes, and mark state is written into the cycle checkpoint on every
   draft, so a tent loss rewinds the economy but not the build. On a cycle's
   first Widow kill, her signature replaces one offer in that night's draft
   pool; it is the only mark that survives a rollover, so later cycles start
   with the trophies already won. `widow_claimed_cycle` lives in the checkpoint
   so a replayed night can re-earn it.
4. **Mark effects** — hooks in bite, dash and survival (eat, heal, pickup); no
   bark marks in v1.3. No pure flat damage: every mark changes timing, targeting
   or a resource. Each has one verb and a distinct feedback signature — colour,
   particles and sound — so the player can always say why a hit did what it did.
   `Enemies.damage` returns the damage dealt; `Dog.hurt` accepts the attacker.
5. **Draft flow and save v4** — a dedicated `draft_pending` substate, not the
   generic menu; `resolve_draft(i)` is the headless API the UI and the harness
   both call; the dawn countdown waits for resolution. Save schema v4 with
   version-dispatched v1/v2→v3→v4 migration; mark state lives in `save_run`,
   the checkpoint and `restore_run`; a static v3 fixture test proves cycle,
   checkpoint, slots, Rowan and towers survive with empty marks.
6. **Draft UI + evidence** — one card row and a HUD tray; retained screenshots
   of both, plus a run-and-observe pass of the draft.
7. **Balance + regression** — a no-mark control policy, staged seeds (25×3
   cycles for policies; 10×1 for ablations), numeric thresholds (no mark adds
   more than 15 points of survival on any night; no mark shifts Widow kill time
   by more than 25%), acceptance rows in `print_report`, and
   `production/qa/balance-v1.3.md`.

## MVP — v1.4 scope (complete, 2026-11-09)

Seven player-feedback items. The theme: the camp should be the player's own, and
the game should stop handing out structure the player did not ask for.

Shipped and closed: nine stories in `production/epics/merchant-and-slots/`, a
840-check suite green, the v1.4 sweep in `production/qa/balance-v1.4.md`, and
the retrospective in `production/retrospectives/`. The sweep moved the
difficulty wall from cycle 2 to cycle 3 and left the merchant's price table
unvalidated (the daily cap binds first) — both are v1.5 concerns, not v1.4
failures.

1. **Free slot placement** — no empty pads are drawn. The HUD shows
   `SLOTS AVAILABLE — N`; pressing `B` marks buildable ground (only in placement
   mode), and `E` on a marked spot under the dog opens the tower menu. Placing
   is free, the tower still costs its price, and salvaging removes the spot and
   returns the slot. Buildable ground sits 14–42 px from the lanes and clears
   the tent, fire, dog spawn and resource nodes.
2. **Rowan gathers at a node** — his Gather order walks him to the nearest
   un-depleted wood or stone node rather than a fixed empty point. He works it
   without consuming charges; payouts are unchanged; the node stays available
   to the player.
3. **Hold to gather** — holding `E` at a resource chains swings until the node
   depletes, then stops until `E` is released. A tap still gathers once.
4. **Battle drops** — enemies drop a data-driven loot table during the night,
   including a new wood pickup, so a broken tower can be repaired from the
   night's own dead. Normal enemies: 16% berry/herb, 12% wood. Carapace: 50%
   stone. The Widow pays a direct bounty. Drops die at dawn, so they cannot be
   hoarded.
5. **The tent becomes a merchant** — its menu offers camp upgrades, three daily
   Fang Marks and resource trades. Marks cost berries/herbs only, at most one
   purchase per day, with offers seeded per day and persisted. This is the
   upgrade path: upgrading is a decision, not a dawn modal.
6. **No forced draft** — the dawn draft, its reroll and its UI are removed.
   Save schema v5 stores towers by coordinate instead of pad index, plus the
   merchant's offers and purchase lock and Rowan's target; v1–v4 saves migrate
   through the full chain. The Widow's signature is now granted free on the
   cycle's first Widow kill.
7. **No enemy counts** — wave banners show atmosphere and the wave number only;
   the Scout report gives the wave count and flavour, never enemy composition.

## MVP — v1.5 scope (complete, 2026-11-10)

No new content. Seven playthrough notes reduce to four changes and one
deferral. The theme: the interface stops talking over the game, and the later
nights apply pressure to a built camp instead of a fresh one.

1. **Quieter messages** — the night-to-day transition shows no banners at all;
   the HUD carries the day/night state. Between waves there is no text: the
   wave pips and the repair prompt carry it. The wave-start banner stays, drawn
   smaller and without its full-width band. Event toasts stay bottom-centre,
   lose their panel, use the tightest spacing and live roughly 30% shorter.
   (Notes 3, 4, 8.)
2. **Merchant mark detail pane** — mark rows stay one line; selecting one shows
   its full effect, numbers and held/cap in a detail strip inside the panel, so
   a mark can be understood before it is bought. (Note 2.)
3. **Gradual berry heal** — one berry restores 10 HP immediately and 10 more
   over 4 s, with a consumption cooldown (proposed 3 s, data-driven) so berries
   cannot be chained into burst healing. Passive day regen and Red Tooth are
   unchanged. (Note 7.)
4. **Night throughput and lanes** — nights 3–5 get more total enemies, and
   waves split across more gates so one kill zone cannot cover every lane. The
   Widow is unchanged. Night 1–2 counts are exposed as a tunable value (default
   1.0) and move only on playtest evidence. Spawn spacing is deliberately not
   tightened: the player's two Ember Braziers are splash towers, and clumping
   enemies rewards them. (Note 6.)
5. **Deferred** — separate music and SFX muting is agreed but lands after v1.5.
   (Note 5.)

Art has no concrete item in this feedback pass; the UI work above is the visual
change. **The v1.6 visual pass below is that named art item.**

The v1.4 close left the merchant price table unvalidated. The v1.5 sweep
re-checks it, but no price change is planned unless the sweep finds one.

Evidence: the v1.5 balance sweep and a manual playthrough of the changed
nights, in `production/qa/balance-v1.5.md`.

## MVP — v1.6 scope (visual pass, complete)

Seven items close the gap the 2× resolution pass left open: the cast and towers
are native 2× Aseprite, but the world, props and lighting are still procedural
and upscaled. No new content.

1. **Night readability first** — lift the ambient night floor and add a
   blue-moon grade with warm firelight pools and soft contact shadows. Prove the
   grading approach before redrawing a single prop.
2. **Vegetation sprite set** — native 2× Aseprite for tree ×3, pine ×2, rock ×3,
   bush ×2 and herb, each with a ground anchor, variant metadata and the
   existing seeded placement; replaces `draw_tree`, `draw_pine`, `draw_rock`,
   `draw_bush` and `draw_herb` in `art_builder.gd`.
3. **Camp and economy sprite set** — native 2× tent ×4 camp tiers, campfire ×4
   fire tiers, log seat, resource-node states (charges and shake), and pickups
   ×4 (berry, herb, wood, stone); keeps the current simulation footprints.
4. **Build and combat feedback** — native 2× placement ring, salvage marker,
   arrows, fireballs and impact decals, so free-slot placement and the towers
   read at the same fidelity as the cast.
5. **Ground, decals and background** — rebake the 960×540 background with a
   tiled ground texture, a defined clearing edge, path and camp detail, plus
   sprite decals (grass tufts, flowers, pebbles, roots) so the ground varies
   instead of repeating noise. The seeded layout stays.
6. **World assembly** — `ArtLibrary` loads the prop set; `world_view` and
   `art_builder` blit sprites and keep the procedural path as a fallback until
   the swap is verified. Y-sort, anchors and the existing tests stay unchanged.
7. **Atmosphere and evidence** — contact shadows under actors and props,
   embers, fireflies, ground-mist bands and a native 2× vignette, with
   firelight flicker; a screenshot matrix of dawn/day/dusk/night and every
   prop/tier in `production/qa/evidence/`, plus the full suite green.

## MVP — v1.7 scope (in progress)

No new content. Two design changes: occupied defenses persist across a cycle,
and the late curve is targeted for a data-only retune under that stronger camp.

1. **Cycle persistence** — every occupied tower and its level carries into the
   next cycle exactly as built; empty pad scaffolding and per-frame timers are
   cleared and nothing is auto-salvaged. Save schema v6 and the cycle
   checkpoint round-trip the occupied pads by coordinate, including exact HP,
   max HP, broken state and historical spend. (Implemented in the working tree;
   covered by the cycle/save tests.)
2. **Late-curve retune** — an approved deterministic search over
   `enemy.hp_per_cycle`, `enemy.dmg_per_cycle` and a single `cycle_add` group
   (only one group may change). Every candidate is measured at 25 seeds × 3
   cycles against the v1.5 bands. The search is bracketed but **not accepted**:
   no allowed candidate puts cycle-3 night 3 into 36–48% while keeping cycle-3
   night 4 in 24–44%. Balance data therefore stays at the mechanics baseline
   (`hp_per_cycle 1.60`, `dmg_per_cycle 1.15`, all `cycle_add` unchanged)
   pending a design decision. Evidence: `production/qa/balance-v1.7.md`.
3. **Data-driven scaling test** — `tests/unit/difficulty_scaling_test.gd`
   reads every night/cycle multiplier from `data/difficulty.json` instead of
   restating 1.16 / 1.60 / 1.15, and checks compounded cycle 3.
4. **Final evidence** — full suite plus a 25-seed final sweep with 10 ablation
   seeds, recorded in `production/qa/balance-v1.7.md`.

## Out of scope
- No between-*session* meta-progression: cycles continue one run, they do not
  unlock anything for a fresh save.
- No save slots beyond the best night, the current run and its cycle checkpoint.
- No weapon trees, stances, loadouts or character swaps — the bite stays the
  weapon; Fang Marks are the only build axis.
- No bark marks in v1.4 or v1.5; bark stays a baseline tool. A Voice family and
  the execute mark are deferred beyond v1.5.
- No rarity system; merchant offers are unweighted in v1.4.
- No mark crafting, reroll currency, inventory cap, removal, respec or selling.
- No second NPC and no tabbed merchant UI beyond its three sections (upgrades,
  marks, trades).
- Marks do not affect towers, Rowan or resource gains; Scavenge changes pickup
  and berry timing, not yield.
- No enemy resistances or counter-enemies added to answer a dominant mark —
  tune numbers instead.
- At most one mark purchase per day; a replayed day does not grant a second.
- No achievements.

v1.7 retune:
- No lever outside the approved grid: no per-night HP or damage, spawn spacing,
  speed, Widow, tower/enemy base stats, drops, merchant, marks, economy or
  manual-salvage changes. `cycle_add` may move only for spitter, splitter or
  armored, and only one group may change.
- The retune itself adds no save-schema change. Cycle persistence advances the
  save schema to v6 and adds the defense snapshot to the cycle checkpoint.

v1.6 visual pass:
- No gameplay, balance, wave, mark, merchant, save-schema or content changes —
  the pass changes only what the player sees.
- No 8-direction or attack/block/hurt/die sprite sets; the 40×48 dog cell is
  sized for them, but this pass keeps front-facing + horizontal flip and
  idle/run.
- No full style, palette or resolution reset; `palette.gd` stays the single
  source of colour and 960×540 stays the canvas.
- No native redraw of the runtime UI font or HUD layout; text stays generated.
- No new enemies, towers or marks; no weather system with gameplay effects.
- Actor and prop art comes from the committed Aseprite set; the seeded
  ground/background, light map, grades and icons are generated at runtime.
  Audio stays synthesized; separate music/SFX muting remains deferred.

## Build order

v1.7 (in progress), riskiest first:

1. Cycle persistence and checkpoint/save round-trip *(occupied pads by
   coordinate; save schema v6)*
2. Late-curve search *(`difficulty`/`waves` data, 25 seeds × 3 cycles)* —
   **blocked on the night-13 band; no approved candidate accepted**
3. Data-driven scaling test and cycle totals *(test-only)*
4. Full suite, final sweep and `production/qa/balance-v1.7.md`

v1.6 (complete, visual pass), riskiest first:

1. Night grading and ambient-lift spike *(`light_view`, grade shader, tests;
   smallest diff, proves readability)*
2. Vegetation family and the world-assembly swap *(one family end-to-end;
   procedural fallback for the rest)*
3. Camp and economy sprite set *(tent, campfire, nodes, pickups)*
4. Build and combat feedback sprites *(placement ring, salvage, arrows,
   fireballs, impacts)*
5. Ground, decals and background rebake *(after the sprite style is calibrated)*
6. Atmosphere layer *(shadows, embers, fireflies, mist, native vignette)*
7. Evidence matrix, tests and docs *(closes the pass)*

v1.5 (complete), riskiest first:

1. Gradual berry heal and its cooldown *(dog state, night behaviour, tests)*
2. Night throughput and lane split *(waves/difficulty data, balance harness)*
3. Quiet messages *(fx_view, game.gd, waves.gd; no new state)*
4. Merchant mark detail pane *(menu option data, fx_view layout)*
5. Balance sweep, manual playthrough and `production/qa/balance-v1.5.md`

v1.4 (complete):

1. Save v5 and the dynamic pad model *(pad coordinates, v4→v5 migration, fix
   the migration chain that would skip v4→v5, checkpoint pad clearing, Rowan
   target persistence, merchant state)*
2. Buildable ground and placement mode *(`B` markers, spot validation,
   `try_place_build`, tutorial/debug/title text)*
3. Salvage returns the slot *(pad removal, menu close)*
4. Merchant replaces the draft *(root + marks + trades menus, purchase lock,
   remove all `draft_*` state, UI and tests)*
5. Widow signature granted free on first kill *(`signature_to_grant`)*
6. Rowan node targeting and hold-to-gather *(independent, small)*
7. Battle drop tables and the wood pickup *(data-driven, tuned by the sweep)*
8. Wave flavour text and the Scout preview *(text only)*
9. Test suite and balance harness adaptation, full sweep, manual plan

v1.3 (complete):

1. Mark roster, `data/fang_marks.json`, validator and a pure draft module
   *(dedicated RNG, pool and stack rules, offer persistence; unit tests; no
   `Game` wiring and no UI)*
2. Persistence spine and save v4 *(mark state on `Game`, save/load,
   version-dispatched migration, checkpoint capture/restore updated on every
   draft, `restore_run`, v3 fixture test)*
3. Harness integration *(`Enemies.damage` returns dealt damage, `Dog.hurt` takes
   the attacker, `balance_sim` resolves the draft, no-mark control; active and
   passive stay green)*
4. Bite family effects and stacking tests *(the baseline weapon first)*
5. Dash and survival families *(one at a time, each with a policy and an
   ablation run)*
6. Draft UI, HUD tray, retained screenshots and run-and-observe *(after the
   data and hook contract is settled)*
7. Widow signatures into the night-5 pool and `widow_claimed_cycle`
8. Full sweep, `production/qa/balance-v1.3.md` and regression

---

**Who it's for:** tower-defense and action-RPG players who want a short,
readable run that becomes a personal build.

**Pillars:** readable night pressure; a two-clock economy where berries both
heal and build; **two hands, two builds** — the human builds the camp, the dog
builds himself; every loss is recoverable except the tent. Two runs with the
same towers play differently because the dog fights differently, not because he
hits harder. *If a mark makes the bite hit harder but not differently, it fails
the third pillar.*

**Art & audio direction:** existing Aseprite cast and tiers; each mark uses a
one-icon shop row and a distinct colour/particle/sound signature, with a
synthesized purchase chime. Buildable ground is a pulsing gold ring that only
appears in placement mode. v1.6 adds native 2× props and ground, warm firelight
against cold blue night, a 1px ink outline and three-value shading, palette
locked to `palette.gd`; silhouettes must read at 960×540. Audio stays
synthesized; separate music/SFX muting remains deferred.

**Reference game:** *Hades* — the 1-of-3 boon choice between chambers. The MVP
keeps stacking modifiers and a boss-drop boon, but the choice is a merchant's
stock rather than a modal; it does not take the meta-progression.

**Visual reference:** *Kingdom Rush* — readable tower silhouettes, lane framing
and strong night contrast. The pass keeps our top-down camp, 1px outline and
limited palette; it does not take the lane-path camera or the cartoon
proportions.
