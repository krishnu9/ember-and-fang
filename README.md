# Pip and the Long Night

A hand-drawn pixel-art tower defense game about a small dog knight defending his sleeping human's camp from nightly spider hordes in an enchanted forest.

> Sir Rowan sleeps. Sir Pip must hold the camp till dawn.

This is the **Godot 4.7 port** of the original Canvas2D web game. Characters and towers are Aseprite sprites in `assets/sprites` (rebuilt with `./tools/aseprite/build.sh`), authored at 2× the original pixel scale; props, lighting, the UI font and sound are still generated in code. The lantern game's night theme is recorded: `assets/audio/`, with its source in `tools/music/night-theme/`.

## Sprites

The character and tower art lives in `tools/aseprite/*.lua` and is rendered headlessly by Aseprite:

```bash
./tools/aseprite/build.sh          # rebuild every .aseprite + PNG
```

Each generator writes `<name>.aseprite` next to its exported `tag_frame.png` files, so the sprite can be edited by hand in Aseprite and re-exported with the same script.

## Run it

Requires [Godot 4.7](https://godotengine.org/) (standard build, GL Compatibility renderer).

A macOS build is vendored at `tools/Godot.app` (git-ignored, so it stays on this machine). Use the launcher so nobody has to find Godot on `PATH`:

```bash
./run.sh
```

The launcher uses `tools/Godot.app` if present and falls back to `godot` on `PATH`. Or open `project.godot` in the Godot editor and press **F5**.

The window opens at 1920×1080; the game renders at a fixed logical resolution of **960×540** (2× the original 480×270 simulation space) with nearest-neighbour filtering and integer scaling.

## How to play

A new game opens with a short first night that teaches light, building, lamps and barking, and can be skipped.

Towers shoot only what the light touches, and Sir Pip carries the light. Hold the camp for **5 nights** of three waves each. The Widow comes on the last one.

| Input | Action |
| --- | --- |
| Click the ground | Send Pip there. Pip guards that spot and bites what comes close |
| Click a spider | Send Pip after it. Lit, it becomes the towers' first target too |
| Click a stump | Build, by day or night |
| Click a tower | Upgrade or sell it (full refund by day) |
| `Space` | Bark: shoves spiders back and frees webbed towers |
| `Esc` / right click | Pause / close a panel |
| `M` / `F` | Sound / full screen |

- **Arrow** shoots fast bolts at lit spiders.
- **Brazier** lobs fire that splashes, burns through armour and gives a little light.
- **Bramble** slows and cuts, even in the dark.
- **Lamp post** keeps a stretch of path lit without Pip.

Spiders drop embers, the only currency. Pip has to fetch them before they go cold. Each dawn Pip learns one of three tricks. The run is saved by day, so a lost night can be tried again.

### The Long Night

The second mode on the title screen. You get one day to build, then a night that never ends. Every fifth wave you make camp: build, upgrade, and take one of three gifts waiting at the fire. The Widow comes every tenth wave, spiders keep getting tougher, and the tent only mends if you choose that gift. Your score is the number of waves cleared. The run is saved at each camp and ends for good when the tent falls.

`./run.sh --headless res://tests/lantern_long_sim.tscn -- 30` plays 30 runs with a simple bot, for tuning `long_night` in `data/lantern.json`.

The rules are in `scripts/lantern/`, and every balance number is in `data/lantern.json`. The sprites in `assets/lantern/` are cut from the paintings in `art/forge/` by `tools/lantern/cut_paintings.py` (Python with numpy and Pillow). `make_art.py` next to it draws the signs and the older sprites; running it overwrites the painted ones.

### The earlier game

The WASD version, with its campaign and the Long Night endless mode, is still in the project and still covered by the tests. Everything below about its architecture, rendering, save data and debug flags describes that version:

```bash
./run.sh res://scenes/main.tscn
./run.sh res://scenes/main.tscn -- --auto-start --mode=endless
```

## Tests

A headless parity suite covers art bakes, world layout, RNG determinism, movement, gathering, the three tower types, combat, boss summons, dog KO/revive, menus, wave flow, win/lose transitions, save data, particles, collision and the lighting mask.

```bash
./run.sh --headless res://tests/test_runner.tscn
```

The process exits non-zero if any check fails.

## Architecture

The port keeps the original modules' responsibilities but uses idiomatic Godot features where they reduce code:

```
scenes/lantern.tscn         the game: LanternMain, world, night shader, UI
scripts/lantern/            its rules (LanternGame), map, views and save
scenes/main.tscn            earlier game: Main + the draw layers
scripts/main.gd             boot, frame driver, mouse state, screenshots
scripts/autoload/           Events, ArtLibrary, Audio, SaveGame, UITheme,
                            InputSetup, Debug
scripts/art/                PixelSurface (CPU RGBA rasterizer), CanvasPainter,
                            WorldArt (native-density ground, trees, rocks),
                            ArtBuilder (all procedural art), BitmapFont
scripts/core/               Game (state machine), GameWorld, Dog, Enemy,
                            Enemies, Tower, Towers, WaveRunner, Particles,
                            WorldLayout, EnemyData, TowerData, Tutorial
scripts/ui/                 WorldView, LightView, AtmosphereView,
                            FxView (HUD/menus/screens)
scripts/fx/light_map.gd     darkness mask with radial light holes
tests/                      headless test scene
```

### Rendering

The original drew straight to a Canvas2D context. Two equivalents replace it:

- **`PixelSurface`** — an RGBA8 byte-buffer rasterizer with the same primitives, transform stack and alpha blending. Used for one-time bakes (world background, standing trees, bushes and rocks, icons).
- **`CanvasPainter`** — the same API, but commands go to a `CanvasItem` during `_draw()`. Used for animated props (fire, tent, pads, herbs), so they keep their exact frame-by-frame animation without baking hundreds of textures.

The screen is split into five draw layers to keep ordering and texture filtering correct:

1. **WorldView** — shaken world layer: background, pads, y-sorted actors.
2. **LightView** — darkness mask, warm fire glows and watching eyes.
3. **AtmosphereView** — low sun, mist, dew and fireflies at dusk and dawn. It also defines each phase's colour grade and cast shadows.
4. **HealthBars** — tower and enemy health, above the darkness.
5. **FxView** — night outlines on spiders, projectiles, particles, floaters, HUD, menus and screens.

### Lighting

The web build painted a dark rectangle then erased radial gradients with `destination-out`. The port builds the equivalent alpha mask on a 160×90 CPU buffer (`LightMap`) and draws it back over the world with bilinear filtering — same shape, same falloff, no shaders.

### Text

The 5×7 bitmap font is ported glyph-for-glyph. Glyphs are baked into tiny white textures and drawn with `modulate`, which keeps text crisp at any scale and works from both Controls and custom `_draw` code. (Godot's built-in font system has no public runtime character-to-glyph API, so a custom renderer is the direct analogue.)

### Audio

`Audio` synthesises everything in memory as `AudioStreamWAV`:

- SFX from the original note tables, noise bursts and envelopes,
- a looped four-chord ambient pad with randomised plucks,
- a filtered wind bed and cricket chirps,
- master mute through `AudioServer`.

### Save data

The best night survived is stored in `user://emberfang.cfg` (the web build used `localStorage`).

### Debugging

`Debug` replaces `window.__game`. `Debug.game` exposes the live `Game` instance, and CLI flags after `--` help with verification:

```bash
# start immediately, build a tower, capture a frame, quit
./run.sh res://scenes/main.tscn -- --auto-start --resources=999 --build=brazier \
  --phase=night --capture=/tmp/shot.png --frames=60
```

Supported flags: `--auto-start`, `--phase=title|night|dawn|win|gameover`, `--day=N`, `--build=arrow|bramble|brazier|lantern`, `--resources=N`, `--open-menu=pad|camp|rowan`, `--paused`, `--tutorial`, `--capture=PATH`, `--frames=N`, `--keep-open`.

### Parity notes

The game logic is a direct port: same constants, stat tables, wave composition, costs, timings and steering. Intentional deviations are limited to engine-level details:

- lighting uses a CPU alpha mask instead of Canvas2D compositing (visually equivalent),
- the ground, treeline, trees, bushes and rocks are redrawn at native 960×540 density; gathering nodes keep their positions, the decorative treeline does not,
- the clickable title/end screens use Godot's input loop rather than DOM events,
- the OS pointer is hidden and a pixel crosshair is drawn, matching `cursor: none`,
- debug hooks live on an autoload instead of `window.__game`.

## Credits

Design, code and procedural pixel art by the project authors. Inspired by the bond between a good dog and a very sleepy knight.
