# Ember & Fang — Master Architecture

## Document Status

- Version: 3
- Last Updated: 2026-11-11
- Engine: Godot 4.7 (GL Compatibility renderer)
- GDDs Covered: `design/gdd/game-concept.md`; `design/gdd/systems-index.md` (34 systems); `design/gdd/world-renderer.md` (system 21). Systems 1–20 and 22–34 have no per-system GDD yet.
- ADRs Referenced: ADR-0001 (depth sort key) and ADR-0002 (native-2× registry and anchors), both Accepted 2026-11-11. See **ADR Audit**.
- TD-ARCHITECTURE: 2026-11-11 — REJECT on Version 1; CONCERNS on Version 2; REVISED after CONCERNS in Version 3.
- LP-FEASIBILITY: 2026-11-11 — CONCERNS (accepted). Reviewed Version 1; its findings were applied in Versions 2–3.

This document describes the build as it stands at v1.5, plus the v1.6 visual pass.
It is not a greenfield design. 28 of the 34 systems are implemented. The suite
runs **952 checks with 0 failures** (re-run 2026-11-11, exit code 0).

Version 2 corrected the errors that the two Phase 7b gates found. Version 3
applies the six findings that remained in Version 2. The largest Version 1 error
was in the determinism record: the document named three RNG bypasses. There are
50 global `randf()`/`randi()` call sites, and the global stream is never seeded.

---

## Engine Knowledge Gap Summary

The model training data covers Godot up to about 4.3. Versions 4.4, 4.5, 4.6 and
4.7 came after the cutoff. The project pins 4.7, so every API call in new code
needs a check against `docs/engine-reference/godot/`.

| Domain | Risk | Exposure in this codebase |
|---|---|---|
| Rendering — glow | HIGH — **open** | 4.6 moved glow before tonemapping. `light_map.gd` and the vignette composite rely on blend order. See OQ-10. |
| Rendering — line feather | HIGH | 4.7 removed the anti-aliased feather from `CanvasItem` lines. **Not applicable**: `scripts/` has **0** `draw_line` call sites. |
| GDScript — typed returns | HIGH — **open** | 4.7 tightens typed-return overrides. Four files extend `Node2D`: `main.gd`, `world_view.gd`, `light_view.gd`, `fx_view.gd`. Check each override against `breaking-changes.md` at upgrade. |
| GDScript — packed arrays | HIGH — **open** | 4.7 changes packed-array element writes. `PixelSurface` writes single elements (`data[i] = …`). See OQ-11. |
| Input — device IDs | MEDIUM | 4.7 changes device-ID handling. **Not applicable**: `scripts/` has **0** `.device` comparisons. |
| UI — dual focus | MEDIUM | `fx_view.gd` draws with `_draw()` and holds no `Control` nodes, so focus changes do not apply. |
| Physics | NONE | The project uses no physics body or Jolt feature. |
| Audio | **Unreviewed** | `docs/engine-reference/godot/modules/audio.md` exists and no one has read it. Owner: audio-director. Resolve before system 26 changes. See OQ-12. |

The two **Not applicable** rows were verified against the code, not assumed: a
grep for `draw_line` and a grep for `.device` each return zero hits across
`scripts/`.

A second gap runs the other way. The installed editor reports
`Godot Engine v4.7.stable.official.5b4e0cb0f`. The reference documents up to
4.7.2, so the reference sits ahead by patch level only. The warning stands, but
it is smaller than `VERSION.md`'s `NOT DETERMINED` line implies. Re-probe on CI.

---

## System Layer Map

```text
┌──────────────────────────────────────────────────────────────────────┐
│ PRESENTATION  21 World Renderer   22 Night Lighting                  │
│               23 HUD              24 UI Theme                        │
│               25 Particles        26 Audio                           │
│               31 Combat Feedback  32 Atmosphere                      │
│               + 20 (draw half)    + 27/28/29/30 as asset batches     │
├──────────────────────────────────────────────────────────────────────┤
│ FEATURE       8 Phase Loop        10 Fang Marks     12 Waves         │
│               13 Tower Defence    15 Camp           16 Cycle         │
│               17 Merchant         18 Sir Rowan      19 Tutorial      │
│               + Game / GameWorld — run coordinator                   │
├──────────────────────────────────────────────────────────────────────┤
│ CORE          9 Player Character  11 Enemy Behaviour  14 World & Nodes│
├──────────────────────────────────────────────────────────────────────┤
│ FOUNDATION    1 World Layout  2 Palette  3 RNG  4 Game Data  5 Events│
│               6 Input  7 Save  33 Diagnostics & Play Log             │
│               34 Balance Harness  + 20 (bake/registry half)          │
└──────────────────────────────────────────────────────────────────────┘
```

### Layer rules

The layer describes what a module may **write**, and when the engine may **call**
it. It does not describe what a module may **read**. Reads go up the map all the
time. Writes do not.

- **Foundation** writes only its own store. It holds constants, seed math, tables,
  persistence and diagnostics. It may read run state at call time.
- **Core** owns one world object. It writes that object and reads Foundation.
- **Feature** owns the run rules. It writes run state through `Game`.
- **Presentation** reads everything and writes nothing. It holds no run state.

### Three decisions behind the map

1. **System 20 splits across two layers.** `ArtLibrary` bakes art at boot and
   owns the lookup registry, so that half sits in Foundation. The draw helpers in
   `ArtBuilder` sit in Presentation. The split follows the seam between the
   `bake_*` and `make_*` half and the `draw_*` half in `art_builder.gd`.
2. **System 6 Input sits in Foundation**, although the systems index lists its
   category as Core. It wraps an engine API and reads no game state. The layer is
   the technical boundary, not the category label.
3. **`game.gd` is the Feature-layer run coordinator.** It owns run state and calls
   every other layer in one fixed order. Each future feature GDD must declare the
   state it adds to `Game`.

### Layer boundary note

Eighteen index edges point upward through the map. This is not an
initialization error. All game objects are plain `RefCounted` instances.
`Game._init()` constructs `GameWorld`, `Dog` and `Rowan` in a fixed order, and
every other call happens at frame time through the coordinator. So "depends on"
in the index means a data dependency, and not a construction dependency.

| Direction | Edges |
|---|---|
| Foundation → Core | `7 → 9`, `7 → 14`, `34 → 11` |
| Foundation → Feature | `6 → 8`, `7 → 10, 13, 15, 16, 17, 18`, `33 → 8`, `34 → 8, 12, 13` |
| Core → Feature | `9 → 8`, `11 → 8` |
| Core → Presentation | `9 → 25` |
| Feature → Presentation | `19 → 23` |

One edge breaks the spirit of the map: `9 → 25`. `dog.gd` calls
`Particles.spawn_particles` at about 15 sites, so gameplay writes presentation
state directly. System 31 closes this edge. Until then it is a known transitional
edge, and it is the reason system 31 exists.

A future system must not add a **construction-time** upward edge. A read-time
edge needs a row in this table.

---

## Module Ownership

| Module | System | File | Layer |
|---|---|---|---|
| World layout | 1 | `scripts/core/world_layout.gd` | Foundation |
| Palette | 2 | `scripts/autoload/palette.gd` | Foundation |
| RNG | 3 | `scripts/autoload/rng.gd` — `class_name Rng32`; a class, not an autoload | Foundation |
| Game data | 4 | `scripts/core/game_data.gd`, `enemy_data.gd`, `tower_data.gd` | Foundation |
| Event bus | 5 | `scripts/autoload/events.gd` | Foundation |
| Input | 6 | `scripts/autoload/input_setup.gd` | Foundation |
| Save | 7 | `scripts/autoload/save_game.gd` | Foundation |
| Diagnostics | 33 | `scripts/autoload/play_log.gd`, `debug.gd` | Foundation |
| Balance harness | 34 | `tests/balance_sim.gd` | Foundation |
| Player character | 9 | `scripts/core/dog.gd` | Core |
| Enemy behaviour | 11 | `scripts/core/enemy.gd`, `enemies.gd` | Core |
| World & nodes | 14 | `scripts/core/world.gd` | Core |
| Phase loop | 8 | `scripts/core/game.gd` | Feature |
| Fang marks | 10 | `scripts/core/fang_marks.gd` | Feature |
| Waves | 12 | `scripts/core/waves.gd` | Feature |
| Tower defence | 13 | `scripts/core/tower.gd`, `towers.gd` | Feature |
| Camp | 15 | `scripts/core/game.gd` (camp menu and tent) | Feature |
| Cycle | 16 | `scripts/core/game.gd` (checkpoint and rollover) | Feature |
| Merchant | 17 | `scripts/core/game.gd` (offers and prices) | Feature |
| Sir Rowan | 18 | `scripts/core/rowan.gd` | Feature |
| Tutorial | 19 | `scripts/core/tutorial.gd` | Feature |
| Art library | 20 | `scripts/autoload/art_library.gd` | Foundation |
| Art builder | 20 | `scripts/art/art_builder.gd` | Presentation |
| World renderer | 21 | `scripts/ui/world_view.gd` | Presentation |
| Health bars | 21 | `scripts/ui/health_bars.gd` — GDD R16. Sits after `LightView`, before `FxView` | Presentation |
| Night lighting | 22 | `scripts/fx/light_map.gd`, `scripts/ui/light_view.gd` | Presentation |
| HUD | 23 | `scripts/ui/fx_view.gd` (HUD half) | Presentation |
| UI theme | 24 | `scripts/autoload/ui_theme.gd`, `scripts/art/bitmap_font.gd` | Presentation |
| Particles | 25 | `scripts/core/particles.gd` | Presentation |
| Audio | 26 | `scripts/autoload/audio.gd` | Presentation |
| Native-2× pipeline | 27 | **Build-time only** — `tools/aseprite/`. The runtime contract lives in system 20. | — |
| World assembly | 28 | Asset batch through `ArtBuilder.bake_*` and the `ArtLibrary` registry | Presentation |
| Camp art set | 29 | Asset batch through the same contract | Presentation |
| Ground & decals | 30 | Asset batch through the same contract | Presentation |
| Combat feedback | 31 | `scripts/fx/combat_feedback.gd` — *to create* | Presentation |
| Atmosphere | 32 | `scripts/fx/atmosphere.gd` + `scripts/ui/atmosphere_view.gd` — *to create* | Presentation |
| Main loop | — | `scripts/main.gd` | Presentation |

Systems 27, 28, 29 and 30 have no runtime module, and that is correct. The
systems index resolves them at F3 and F4: system 20 absorbs 27's runtime half
(registry, anchors, ground/prop split, prop RNG stream), and 28, 29 and 30 are
asset families delivered through one shared contract. They are story batches with
retained evidence, not new files.

System 32 follows the `light_map.gd` / `light_view.gd` pair: one module for state
and baking, one node for drawing above the mask.

Files with **no owner** in the table are a defect. `util.gd` is a helper library
and holds no state.

### The two drawing contracts

The codebase already has one drawing command set with two backends. This is the
most important structural fact in the document.

| Contract | Class | File | Backend |
|---|---|---|---|
| **Bake** | `PixelSurface` | `scripts/art/pixel_surface.gd` | Offscreen `PackedByteArray`, then `Image` and `ImageTexture` |
| **Draw** | `CanvasPainter` | `scripts/art/canvas_painter.gd` | Live `CanvasItem` inside `_draw()` |

Both classes expose `px()`, `circle()`, `ellipse()`, `line()`, `translate()`,
`rotate()`, `scale()`, `push()`, `pop()` and `reset_transform()`. The same
drawing code can bake a sprite once, or paint it every frame. Systems 27, 28, 29
and 30 plug into `PixelSurface`. Systems 21 and 32 plug into `CanvasPainter`. No
new drawing contract is needed for v1.6.

`CanvasPainter` also emits a `draw_rect` fast path for single pixels. Every new
draw path must use it.

---

## Data Flow

### Flow 1 — Frame update

```text
main.gd::_process(delta)
  ├─ clamp dt to 0.05
  ├─ read mouse position and buttons
  ├─ game.update(dt)              ← Feature layer
  │    ├─ phase machine
  │    ├─ waves, enemies, towers, dog
  │    ├─ particles and floaters
  │    └─ save at checkpoint phases
  ├─ apply camera shake to world_view.position
  └─ queue_redraw() on world_view, health_bars, light_view, fx_view
```

`game.update()` owns the order. Views read state and draw. A view must not
change state. The one exception is a view that reads the mouse, and `main.gd`
injects that input into `Game.mouse` before the update.

### Flow 2 — Event path (inert)

```text
producer ──emit──► events.gd signal ──?──► subscriber
```

`events.gd` declares 4 signals. `scripts/` emits them **13 times**. The whole
project has **0** `.connect()` calls. Nothing subscribes. The bus is an
observability stub today. Do not build decoupling on it until a subscriber
exists. A future subscriber must connect once at boot and disconnect on exit.

### Flow 3 — Save and load

```text
Game ──save_run(self)──► SaveGame ──JSON──► user://
                                        └─ migrations
```

`game.gd` calls `save_run(self)` at 7 sites and passes the whole game hub.
`save_game.gd:61–62` refuses the write unless `phase` is `day` or `dawn`.
`save_game.gd:77` persists `checkpoint`, which is system 16's state. So system 7
depends on 16 at runtime, although the index lists the edge as `16 → 7`.

This inversion is tolerable because one writer owns the file. It is **not** the
pattern to copy. A new persisted system must register its own slice through
contract F. Otherwise system 7 grows a field for every system, and every save
change touches code that three other systems own.

### Flow 4 — Boot and initialization order

```text
Events → ArtLibrary → Audio → SaveGame → UITheme → InputSetup
       → Debug → PlayLog → Main
```

`ArtLibrary` is second. It loads and whitelists its eager sprites inside its own
`_ready()`, before any view exists. Towers and Rowan do not load here; they load
on first request. The v1.6 anchor table and prop registry must live in
`ArtLibrary`, or stay lazy.

`ArtLibrary._ready()` loads the seven dog sequences and builds a solid-white copy
of `idle`, `run` and `hurt` with a per-pixel GDScript loop at boot. The measured
cost on the reference machine (Apple M2) is **about 14 ms** for 34 dog textures
and 14 white copies; `attack`, `bark` and `eat` whites build on first request,
and `ko` never needs one. Re-measure before the sprite count grows again.

### Flow 5 — v1.6 bake flow

```text
tools/aseprite/build.sh ──► assets/sprites/*.png
                                   │
                     ArtLibrary::_ready()
                       ├─ eager: dog, rabbit, spiders, icons
                       ├─ eager: white copies of 23 frames
                       └─ lazy on first call: dog actions, tower_frames, rowan_frames
                                   │
              ┌────────────────────┴────────────────────┐
       WorldView draws (System 21)              ArtBuilder bakes props
       at RENDER_SCALE 2                        (Systems 27/28/29/30)
                                                 via PixelSurface
```

What exists today:

- 87 PNGs in `assets/sprites/` under 7 folders.
- `_ready()` loads dog, rabbit, spiders and icons eagerly.
- Towers load lazily in `tower_frames(type, level)`.
- Rowan loads lazily in `rowan_frames(state)`, through `_seq_optional`.
- White copies cover 23 frames: dog idle (4), run (6) and hurt (4); rabbit (1);
  spiders (2 each for 4 types). The dog's `attack`, `bark` and `eat` copies are
  lazy; `ko` has none.
- There is **no anchor registration function**. `TOWER_ANCHORS` and
  `ROWAN_ANCHOR` are two constants.

What v1.6 adds, per F3: an anchor table API, a prop registry, the ground/prop
split and the prop RNG stream. All of it belongs to system 20.

Sprites draw 1:1 at their native 2× size. A prop authored on the 480×270 grid and
then doubled fails the native-2× rule in art bible §3. Bake prop surfaces at
960×540 and draw 1:1, or record the exception in the ADR. Mixing the two scales
is the main art-pipeline risk in v1.6.

---

## API Boundaries

Seven contracts. Four describe code that exists. Two are **Planned**, and one is
a rule with no signature.

### A — `ArtLibrary` (loaded PNG accessors)

```gdscript
func bake_world(seed_value: int) -> Texture2D
func dog_frames(state: String) -> Array[Texture2D]
func dog_frame(state: String, frame: int) -> Texture2D
func dog_frame_white(state: String, frame: int) -> Texture2D
func spider(type: String, frame: int) -> Texture2D
func spider_white(type: String, frame: int) -> Texture2D
func tower_frames(type: String, level: int) -> Array[Texture2D]
func rowan_frames(state: String) -> Array[Texture2D]
func vignette() -> Texture2D
func glow() -> Texture2D
```

Rules:

- `frame` wraps modulo the sequence length. A caller does not bound it.
- `spider()` and `spider_white()` fall back to `"crawler"` for an unknown type.
- `dog_frame`, `spider` and `tower_frames` call `_seq`, which **asserts** on
  missing art. They are required art. A broken build stops at the assert.
- The seven dog sequences are required as a set: `idle` 4, `run` 6, `attack` 6,
  `hurt` 4, `bark` 4, `eat` 4, `ko` 6. `_ready()` asserts every count, because
  `_seq` stops at the first gap in silence. An unknown state calls `push_error`
  and falls back to `idle`.
- `rowan_frames` calls `_seq_optional`. It returns an empty array for a missing
  sequence, and the caller draws procedural art.
- `vignette()` and `glow()` are lazy. The first call pays the cost.

### B — `ArtBuilder` (bakes)

A bake returns one of three shapes and never draws to the screen.

```gdscript
# A full surface
func bake_ring() -> ImageTexture
func bake_slash() -> ImageTexture
func bake_vignette() -> ImageTexture
func bake_world_background(seed_value: int) -> ImageTexture

# A single icon, and the whole icon set
func make_icon(name: String) -> ImageTexture
func make_all_icons() -> Dictionary

# An animation set
func bake_herb_frames(count: int = 8) -> Array[Texture2D]
func bake_tent_frames(level: int = 0) -> Array[Texture2D]
func bake_pad_frames(near: bool, count: int = 8) -> Array[Texture2D]
func bake_fireball_frames(count: int = 4) -> Array[Texture2D]

# A prop record
func bake_tree(variant: int, sc: float, golden: bool, mushrooms: bool) -> Dictionary
func bake_pine(variant: int, sc: float) -> Dictionary
func bake_rock(variant: int, sc: float) -> Dictionary
func bake_bush(variant: int, berries: bool) -> Dictionary
func bake_campfire_frames(level: int, count: int = 24) -> Dictionary
func bake_pad_built() -> Dictionary
func bake_pickup(kind: String) -> Dictionary
func bake_arrow_projectile() -> Dictionary
```

The dictionary shape comes from `_bake` at `art_builder.gd:16–24`:

```gdscript
{ "texture": Texture2D, "offset": Vector2(-ox, -oy), "size": Vector2(w, h) }
```

A prop record exists because a prop needs its anchor. A `bake_*` function that
draws to a live `CanvasItem` is a defect: move it to `CanvasPainter`.

### C — `CanvasPainter`

Every `push()` needs a matching `pop()`. An unbalanced pair shifts every later
draw call for the rest of the frame. Use one `push()` per drawing function and
one `pop()` before each return.

### D — `LightMap`

```gdscript
light_map.build(dark: float, lights: Array) -> void
light_map.texture() -> ImageTexture
```

One caller, one call per frame. `light_view.gd:46` is the only `build()` caller,
and `LightView` is the sole writer. A second caller that calls `build()` mid-frame
erases the first caller's holes. A view that needs extra light adds a hole
through the array. It does not call `build()`.

### E — Light holes

Each hole is `[x, y, radius, intensity]` in simulation space. The order of the
array is the priority order. A new light source appends its hole; it does not
re-sort the array.

Intensities today: fire `0.98`, braziers `0.85`, tent `0.80`, dog `0.72`. The dog
has the **lowest** warm intensity. Art bible D1 records this as a divergence: the
dog's hole must reveal at the same strength as the fire, so his `ember` lit side
is the brightest warm pixel. The fix raises the dog, never lowers the camp. Do not
write a test or a rule that preserves `0.72` as correct.

### F — `SaveGame` (Planned — not in the codebase)

```gdscript
save_game.register_slice(id: String, getter: Callable, setter: Callable) -> void
```

The registration takes **no `game` argument**. A slice closure captures its own
owner. This keeps system 7 free of per-system fields.

Five rules the implementing ADR must fix:

1. Registration happens at boot, before `load_run`.
2. Getters run in registration order, inside the save call.
3. A duplicate id is an error, not a silent replace.
4. The envelope version rises when any slice changes shape.
5. A missing slice on an older save takes its default and logs a line.

The current `save_run(self)` path stays until those rules are written.

### G — `CombatFeedback` (Planned — not in the codebase)

```gdscript
CombatFeedback.hit(at: Vector2, kind: String, amount: int) -> void
CombatFeedback.heal(at: Vector2, amount: int) -> void
```

One entry point per combat moment. Systems 9, 11 and 25 call it. System 31 owns
the routing to floaters, particles and sound. A caller must not spawn its own
floaters or particles for a combat moment.

The `kind` vocabulary belongs to the ADR. This document fixes only the two entry
points and the no-direct-spawn rule. About 48 direct spawn sites migrate, and
that migration is part of system 31's cost.

---

## ADR Audit

**Existing ADRs: 2**, both `Accepted` on 2026-11-11: ADR-0001 (depth sort key) and ADR-0002 (native-2× registry and anchors). Four of the six critical decisions remain unwritten: the two-backend drawing contract, seeded RNG streams, the save slice registry and the single mask writer.

**Requirement registry:** `docs/architecture/tr-registry.yaml` exists with
`requirements: []`. Every TR-ID below is therefore **provisional**. The
`/architecture-review` run after the ADRs assigns the permanent IDs.

**Coverage: 2 covered / 32 gaps.** ADR-0001 covers TR-21-001 and ADR-0002 covers TR-20-001. Every other ID below is untraced.

### Technical Requirements Baseline

All 34 entries are provisional. The source is `game-concept.md` and the systems
index. They are **not** derived from per-system GDDs, because no GDD exists.
This baseline is thinner than a GDD-derived one, and every entry carries that
caveat.

| TR-ID | Requirement | System | Source |
|---|---|---|---|
| TR-01-001 | The canvas is 960×540 and the simulation grid is 480×270 at `RENDER_SCALE` 2. Every draw derives from it. | 1 | Index row 1 |
| TR-02-001 | One colour source holds the mask RGB and the resource colours. No view hardcodes a semantic colour. | 2 | Index row 2 |
| TR-03-001 | Run randomness comes from seeded streams. The same seed reproduces the same run. **False today — see the RNG inventory below.** | 3 | Index row 3 |
| TR-04-001 | Nights, towers, marks, Rowan orders and merchant prices load from JSON, not from literals. | 4 | Index row 4 |
| TR-05-001 | Cross-system notification goes through `Events` signals. | 5 | Index row 5, `events.gd` |
| TR-06-001 | Keys and pads map to one command stream. `Main` injects mouse state into `Game`. | 6 | `main.gd:14–75` |
| TR-07-001 | A run persists to disk with an atomic write and a migration chain. | 7 | Index row 7 |
| TR-08-001 | Title, day, dusk, night, dawn, win and game-over run in one state machine. | 8 | `game.gd` phase machine |
| TR-09-001 | Sir Pip moves, attacks, takes damage and is knocked out for 8 s. | 9 | Concept, `dog.gd` |
| TR-10-001 | Fang Marks stack for the run and reset at cycle rollover, except the Widow signatures. | 10 | `fang_marks.gd` |
| TR-11-001 | The Widow and the walking dead perceive, path and attack the camp. | 11 | Index row 11 |
| TR-12-001 | Each night builds an escalating queue. The next wave preview names its content. | 12 | `waves.gd` |
| TR-13-001 | Tower placement, targeting and repair-only nights obey the slot budget. | 13 | `towers.gd` |
| TR-14-001 | Terrain, gathering nodes and the pad grid drive interaction. | 14 | `world.gd` |
| TR-15-001 | The fire, tent, braziers and camp menu drive day actions. | 15 | Index row 15 |
| TR-16-001 | A checkpoint carries across cycles. A tent loss rewinds to it. | 16 | `game.gd:1353–1390` |
| TR-17-001 | Daily merchant offers and prices are seeded per day and persisted. | 17 | `game.gd` merchant block |
| TR-18-001 | Sir Rowan takes one order per day and owns the foreshadow eye pair. | 18 | `rowan.gd` |
| TR-19-001 | The first night teaches without text. | 19 | `tutorial.gd` |
| TR-20-001 | Every sprite is reachable by name. Required art asserts; optional art returns empty. | 20 | `art_library.gd` |
| TR-21-001 | The world draws depth-sorted every frame, and every actor blits once. | 21 | `world_view.gd:62` |
| TR-22-001 | One darkness mask per frame. `LightView` is its sole writer. | 22 | `light_map.gd` |
| TR-23-001 | The HUD shows day, night, wave and resource readouts. | 23 | `fx_view.gd` |
| TR-24-001 | Panels and text come from one shared primitive set. | 24 | `ui_theme.gd` |
| TR-25-001 | Ambient and impact motifs spawn and simulate from the seeded stream. | 25 | `particles.gd` |
| TR-26-001 | Game events play SFX on one bus. | 26 | `audio.gd` |
| TR-27-001 | Props load from `assets/sprites/` at native 2× with a registered anchor. | 27 | Art bible §1–4 |
| TR-28-001 | The treeline and undergrowth populate the world at the art bible densities. | 28 | Art bible §1–4 |
| TR-29-001 | The fire, tent and braziers draw at native 2×. | 29 | Art bible §1–4 |
| TR-30-001 | The ground plane and wear marks draw beneath every actor. | 30 | Art bible §1–4 |
| TR-31-001 | Every hit, damage and heal moment routes through `CombatFeedback`. | 31 | Art bible §1–4 |
| TR-32-001 | Air, motes, vignette and the seven ambient eyes draw above the mask. | 32 | Art bible §1–4 |
| TR-33-001 | A session record is written for diagnostics. | 33 | `play_log.gd` |
| TR-34-001 | A sweep prices each mark reproducibly. | 34 | `tests/balance_sim.gd` |
| TR-perf-001 | **UNSOURCED** — no frame-time budget exists in `project.yaml` or `.claude/docs/technical-preferences.md`. | — | — |
| TR-perf-002 | **UNSOURCED** — no draw-call or memory budget exists in either config. | — | — |

### RNG inventory

There are **50** global `randf()`/`randi()` call sites across 8 files. There is
**no `seed(` call anywhere in `scripts/`**. Godot randomizes the global stream at
startup, so no run reproduces.

| File | Global sites |
|---|---|
| `particles.gd` | 13 |
| `game.gd` | 13 |
| `enemies.gd` | 13 |
| `audio.gd` | 5 |
| `main.gd` | 2 |
| `enemy.gd` | 2 |
| `towers.gd` | 1 |
| `dog.gd` | 1 |

**State-affecting sites (12).** These change gameplay or the run:

`game.gd:176` (builds `world_seed`), `game.gd:893–895` (wander),
`dog.gd:206` (critical hit), `enemy.gd:89` (attack cooldown),
`enemies.gd:13` (spawn jitter), `:405` (Widow's Brood), `:448` (group chance),
`:452–453` (group offset), `:468` (loot roll).

**Cosmetic sites (38).** Particles, audio plucks, camera shake, embers, crickets,
foreshadow placement, `enemy.gd:90` (sprite seed), and `enemies.gd:222`, `:237`
and `:373` (particle spawns only).

Under one global stream every global site perturbs determinism. The split is
migration scope, not risk scope.

**Deterministic, but outside system 3 (2).** `fang_marks.gd:157` and `:175` build
a local `RandomNumberGenerator` and seed it through `seed_for(world_seed, cycle,
day, …)`. They are **not** bypasses. They duplicate the seeding logic that system
3 should own.

The first deliverable of the RNG ADR is a seeded boot and a state-hash replay.
An ADR that fixes only the three sites named in Version 1 would not make TR-03-001
true.

### Traceability gaps

1. **No ADR covers any of the 34 requirements.** The six critical ADRs below
   close the largest gaps.
2. **Two performance requirements have no target.** Do not invent a frame
   budget. Set one from a measurement, then record it.
3. **No requirement cites a per-system GDD.** The first GDD written should carry
   its TR-ID forward, or the registry stays empty.

---

## Required ADRs

`modes.workflow` resolves to `standard` via `modes.rigor`, so only the critical
set binds. The four recommended ADRs are recorded because the v1.6 pass touches
them directly.

### Critical (6)

| ADR | Decision it must record | Why it is critical |
|---|---|---|
| Two-backend drawing contract | `PixelSurface` bakes; `CanvasPainter` draws; one command set | Every v1.6 art item plugs into one of the two. A third backend would duplicate the API. |
| Native-2× registry and anchors | Sprites load at 2× from `assets/sprites/`; one anchor table API in system 20; prop scale rule | Mixing 1:1 actors with doubled props is the main art bug risk. No anchor API exists today. |
| Seeded RNG streams | One seeded source per purpose, through `Rng32`; seed the global stream at boot or remove it; state-hash replay test | 12 state-affecting sites use an unseeded global stream, and no `seed(` call exists. TR-03-001 is false today. |
| Save slice registry | `register_slice(id, getter, setter)` plus the five lifecycle rules | Stops system 7 from growing an unbounded field list. |
| Depth sort key | Sort by `(y, rank, x, id)`, compared by a named static `depth_before` with a strict `<` at every step (ADR-0001) | One key cannot order a ground decal, an actor and a prop at the same `y`. `world_view.gd:62` sorts on `y` alone. |
| Single mask writer | Only `LightView` calls `LightMap.build()` | A second writer erases light holes mid-frame. |

### Recommended (4)

| ADR | Decision |
|---|---|
| Immediate-mode views | Views read state in `_draw()`. They own no `Control` tree and no cached nodes. |
| `Game` field ownership partition | Each feature GDD declares the `Game` fields it adds, so the hub stays auditable. `game.gd` is 2479 lines and 92 functions. |
| Per-phase darkness data-driven | Darkness per phase comes from `GameData`, not the `match` literal in `game.gd:2463`. |
| Atmosphere baked or single-pass | System 32 either bakes its motes or draws them in one pass. It does not add a third full-screen pass. |

The field-ownership partition is recommended for existing fields and **binding
for new ones**. The hub is 5× the 500-line project standard, and contracts F and G
both add work to it.

---

## Architecture Principles

### 1. One drawing command set, two backends

Draw code targets `PixelSurface` or `CanvasPainter`. A new sprite does not add a
third drawing API. **Test:** if a drawing change needs a function that both
classes lack, add it to both, or do not make the change.

### 2. Every value the designer tunes lives in data

Rates, prices, darkness levels and densities come from `GameData`. **Test:** if a
change to a gameplay number needs an edit to a `.gd` file, the value is in the
wrong place.

### 3. One writer per shared surface

The darkness mask, the save file and the depth list each have one writer. A
second writer is a defect, not a feature. **Test:** if two modules can write the
same surface in one frame, name the owner and route the second caller through it.

### 4. Presentation reads, gameplay writes

A view reads `Game` state in `_draw()` and changes nothing. Input reaches
gameplay through `Game.mouse` and the command stream. **Test:** if a `_draw()`
function assigns to a game field, move the logic into `update()`.

### 5. Seeded determinism is a test contract

Every state-affecting random value comes from a seeded stream. **The test fails
today.** No `seed(` call exists, and 12 state-affecting sites use the global
stream. **Test:** a run with a fixed seed and a fixed input script produces the
same state hash. If it does not, find the global `randf()`.

---

## Open Questions

| # | Question | Owner | Must resolve before |
|---|---|---|---|
| OQ-1 | **D8 victory state.** `phase = "win"` is set only by `debug.gd:164`. `game.gd:2477` still returns `0.1` darkness for `"win"`. Is the end screen an interstitial, or is the state dead? | Creative director | System 8 GDD |
| OQ-3 | **No frame-time or draw-call budget** (`TR-perf-001`, `TR-perf-002`). A measurement sets the budget. Record the measurement date and the device list in the ADR. Do not guess. | Technical director | System 32 build |
| OQ-4 | **Is the event bus wired in v1.6, or recorded as a stub?** It has 13 emits and 0 subscribers. | Lead programmer | First new subscriber |
| OQ-5 | `game-concept.md` says "the seven v1.6 items". The index and this document list six new plus three reworked. | Producer | Next concept edit |
| OQ-6 | **Depth sort is `y` only.** The four-key sort needs ADR-0001 Accepted before systems 28 and 30 land. ADR-0001 defines the `rank` order, which GDD R8 holds. | Lead programmer | System 28 build |
| OQ-7 | ~~The boot cost of `_white()` is not measured.~~ **Resolved 2026-11-19:** measured about 14 ms on the Apple M2 for 34 dog textures and 14 white copies (ADR-0004). The three action sequences build their whites lazily. | Performance analyst | Closed |
| OQ-8 | **Prop loading: eager or lazy?** Towers and Rowan already load lazily. Decide the same question for props, and place the anchor table in system 20. | Lead programmer | System 27 build |
| OQ-9 | The installed editor is `4.7.stable`. The reference documents 4.7.2. Record the installed version in `VERSION.md` and re-probe on CI. | DevOps | First release build |
| OQ-10 | **Glow order.** 4.6 moved glow before tonemapping. `light_view.gd` is the exposure. Verify on screen, then record the result. | Technical artist | System 32 build |
| OQ-11 | **Packed-array writes.** `PixelSurface` writes single elements, which 4.7 changed. Test the bake path after an engine upgrade. | Engine programmer | Next engine upgrade |
| OQ-12 | **Audio reference unreviewed.** Read `docs/engine-reference/godot/modules/audio.md` before system 26 changes. | Audio director | System 26 change |

Closed since Version 1:

- **OQ-2 closed.** The art bible already carries the corrected D8 framing at
  `design/art/art-bible.md:21–22` and `:522` ("Not a bible question… concept-doc
  conflict"). No stale claim exists.
