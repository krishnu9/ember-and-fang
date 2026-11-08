# Handoff — Ember & Fang v1.1

Last updated: 2026-11-08 · branch `main` · remote `git@github.com:krishnu9/ember-and-fang.git`

This file is for the next agent. Read it before changing code. The project is a
complete Godot 4.7 port of a web tower-defense game, now with a studio workflow
and a v1.1 content/QA pass.

---

## Run and verify

```bash
./run.sh                                             # play (Godot is vendored)
./run.sh --headless res://tests/test_runner.tscn     # 240 checks, 0 failures
./run.sh --headless res://tests/balance_sim.tscn -- --seeds=50
```

`tools/Godot.app` is gitignored (~333 MB). `run.sh` falls back to `godot` on PATH.

The game renders at **960x540** (2x the 480x270 simulation space) in a 1920x1080
window. Sprites are authored at 2x: dog 40x48 cell / 24x32 body, rabbit 18x16,
spiders 24x20, boss 48x40, towers 128x192 / 128x128 / 128x176. Procedural art
and the world background are scaled 2x at draw/bake time; gameplay still runs in
480x270 simulation units.

Debug-only capture flags (see `scripts/autoload/debug.gd`):

```bash
./run.sh -- --auto-start --day=3 --phase=night --capture=/tmp/n3.png --frames=40
./run.sh -- --auto-start --build=lantern --open-menu=pad --capture=/tmp/menu.png
./run.sh -- --auto-start --break-defense --open-menu=pad --capture=/tmp/broken.png
./run.sh -- --auto-start --tutorial --capture=/tmp/tutorial.png
./run.sh -- --auto-start --spawn=boss,splitter,spitter --phase=night --capture=/tmp/boss.png
```

---

## Layout

| Path | What |
|---|---|
| `scripts/core/` | Game state (`game.gd`), world, dog, enemies, towers, waves, Rowan |
| `scripts/ui/` | `world_view`, `light_view`, `fx_view` (HUD/menus/screens) |
| `scripts/art/`, `scripts/autoload/` | Pixel rasterizers, art, audio, save, debug |
| `assets/sprites/` | Aseprite-generated PNGs + `.aseprite` sources |
| `data/` | `enemies.json`, `towers.json`, `waves.json`, `nights.json`, `rowan_orders.json` |
| `tests/` | Headless parity suite, balance harness, integration + unit checks |
| `design/` | `game-brief.md`, `combat-brief.md`, `economy-brief.md` |
| `production/epics/ember-fang/` | EPIC.md + six stories |
| `production/qa/` | Balance report, playtest guide/report, evidence screenshots |
| `.opencode/skills/` | 49 ported studio workflow skills (see its `_docs/README.md`) |
| `project.yaml` | Workflow config (`modes.rigor: minimal`, engine, code roots) |

---

## What works

- Five-night run, day/night loop, gathering, economy, camp upgrades.
- Three attack towers + **Warden's Lantern** (support aura).
- Bite / dash / bark / berry heal; KO and revive.
- Four original enemies + **Spitter** (ranged) and **Splitter** (splits on death).
- **Sir Rowan day orders**: Gather / Fortify / Scout / Rest, one per day, with
  diminishing returns (1.0 / 0.6 / 0.3 / 0). `scripts/core/rowan.gd`.
- **Named nights** with per-night darkness, Widow foreshadowing on nights 2–4,
  dawn epilogue on night 5. `data/nights.json`.
- Data-driven content with load validation (`scripts/core/game_data.gd`).
- Versioned mid-run save, atomic write, resume at title (`SaveGame` v2).
- Broken defenses stay on the pad and repair for 50% of total spend.
- Compact HUD: left block holds dog/tent/phase; top centre is clear for the
  north lane.
- First-run tutorial: gather → build → call night → bite, a world marker and
  pause-menu skip, persisted in `SaveGame`. `scripts/core/tutorial.gd`.

Verification lives in `tests/`:

- `integration/playthrough_test.gd` — full run through night 5, asserts every
  feature and the win state.
- `integration/content_save_test.gd` — JSON loading, save round-trip, version
  rejection.
- `unit/rowan_orders_test.gd`, `unit/campaign_arc_test.gd`,
  `unit/content_schema_test.gd`, `unit/feedback_fixes_test.gd`.

---

## Open work — start here

### 1. Story 006: playtest (blocked)

`production/epics/ember-fang/story-006-playtest.md` is **Blocked**. One real
playtest exists (the author's, invalid because it used a leaked save with 9999
resources). Four external testers are needed.

- Guide: `production/qa/playtest-session-guide.md`
- Report: `production/qa/playtest-v1.1.md`
- Evidence: `production/qa/evidence/`
- When it is complete: `@story-done production/epics/ember-fang/story-006-playtest.md`

### 2. Difficulty is unvalidated

The balance harness gives a **combat ceiling**, not a win rate: it grants
unlimited materials and never retreats. Current 50-seed result after the v1.1
content pass:

| Night | Survival |
|---|---|
| 1–2 | 100% |
| 3 | 82.5% |
| 4 | 100% |
| 5 | 63.6% |

The automated bot lost night 1 twice on a clean economy. Do **not** tune from
the harness alone; wait for human playtest data. Night 5 remains the intended
spike.

### 3. Export is untested

No Godot export templates are installed, so no build exists. Before shipping:

- create `export_presets.cfg`;
- add `*.json` to the export include filter, or `GameData` will fail outside
  the editor (it reads `res://data/*.json` with `FileAccess`);
- verify the exported game boots and loads data.

### 4. UX note from the live session

Walking from Rowan to the north pad passes the tent; pressing `E` there opens
Camp Upgrades instead of the pad menu (tent radius 46 vs pad 27). Consider a
smaller tent radius or pad prompt priority.

---

## Traps and invariants

- **Never remove `SaveGame.suspended`.** Tests set it so a simulated run cannot
  write a real save. A leaked save previously gave the next session 9999
  resources. The suite must leave no `emberfang_run.json` behind.
- **Movement:** `Util.depenetrate` runs before every move. Removing it lets a
  knocked-back dog wedge inside a tree and become permanently stuck. A
  regression test reproduces this.
- **Balance harness:** `BalanceSim` mutes audio and reseeds around
  `Game.new()` because audio synthesis consumes the global RNG. Keep that or
  determinism breaks.
- **Broken towers:** enemies ignore them (`Enemies._nearest_tower`) and
  `Towers.update` skips them. `Towers.repair` is the only way back.
- **Data files are the content source.** Do not hardcode enemy/tower/wave values
  in scripts; add fields to the loader and validate them.
- **Decorative background trees are not resource nodes.** Only nodes with a
  gather prompt are interactable.
- **`.opencode/skills` is a one-off port** of
  [Donchitos/Claude-Code-Game-Studios](https://github.com/Donchitos/Claude-Code-Game-Studios)
  (MIT; see `_docs/LICENSE-CCGS.md`). Re-port carefully if upstream changes; do
  not drop raw CCGS files in, they depend on Claude Code's runtime.
- **agent-desktop** cannot hold keys in stateless mode. Live play needs a key
  helper (a Swift `CGEvent` script was used); it is fine for windows, clicks and
  screenshots.

---

## Decisions already made

| Decision | Why |
|---|---|
| Removed the boss's extra `1.1^(n−1)` multiplier; kept base HP 460 | Double exponential made night 5 a 28% cliff; now 50% in the harness |
| Spitters in wave 3 only; damage 4, cooldown 2.4s | Wave-2 spitters took night 3 from 82.5% to 70% |
| Splitters `0.5 × night` from night 4 | Five splitters on night 5 turned it into a wall |
| Repair cost = 50% of total spend | "Fewer resources than a rebuild", matches salvage symmetry |
| Rowan orders decay 1.0 / 0.6 / 0.3 / 0 | Encourages rotation instead of repeating one order |
| Compact HUD, no centre panel | North lane was hidden behind the phase panel |
| Repaired nodes moved to y=214 | Two nodes sat behind the ability bar |

---

## Workflow (studio skills)

`project.yaml` sets `modes.rigor: minimal`. The route is:

```
design/game-brief.md -> @create-stories -> @dev-story <-> @story-done
```

Use a skill by mentioning it (`@balance-check`, `@code-review scripts/core`).
Skills are model-invoked, not slash commands. Epic and story statuses are in
`production/epics/ember-fang/`; stories 001–005 are Done, 006 is Blocked.

Before merging to main, run `/ponytail-review` at `lite` and fix must-fix
findings.
