# Ember & Fang

A hand-drawn pixel-art tower defense game about a small dog knight defending his sleeping human's camp from nightly spider hordes in an enchanted forest.

> Sir Rowan sleeps. Sir Pip must hold the camp till dawn.

This is the **Godot 4.7 port** of the original Canvas2D web game. Gameplay, balance and pacing are kept 1:1. Characters and towers are Aseprite sprites in `assets/sprites` (rebuilt with `./tools/aseprite/build.sh`), authored at 2× the original pixel scale; props, lighting, the UI font, music and sound are still generated in code.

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

You survive **5 nights**. Each day you gather and fortify; each night three waves of spiders crawl out of the treeline toward the tent. If the tent falls, the run ends.

The first run opens with a short tutorial: gather, build a Bramble Patch, call nightfall, take a bite. The bottom-right hint keeps the current objective, amber ticks mark the target, and the pause menu (`Backspace`) skips it. It never repeats once finished, and saves with a recorded best skip it.

### Day — gather and build

| Input | Action |
| --- | --- |
| `WASD` / arrows | Move |
| Hold `E` | Gather wood, stone, berries or herbs; hunt by biting rabbits |
| `E` at a build pad | Open the build menu |
| `E` at the tent or campfire | Open camp upgrades |
| Hold `N` | Call nightfall early |

Gather from trees, rocks, berry bushes and herb patches. Nodes regrow every morning. Spend materials on defenses and permanent camp upgrades.

### Night — defend the tent

Spiders follow four lanes in from the north, south, west and east gates. They will attack the tent, your towers, or Sir Pip if he gets close.

| Input | Action |
| --- | --- |
| `LMB` / `J` / `K` | Bite (can crit) |
| `Space` / `Shift` | Dash — a burst of speed with a damaging pass |
| `Q` | Bark — knockback and stun around Sir Pip |
| `R` | Eat a berry to heal |
| `E` at a pad | Upgrade, repair or sell a defense |

Berries are both a resource and your healing supply, so keep some in reserve.

### Defenses

- **Arrow Tower** — cheap, reliable single-target bolts.
- **Bramble Patch** — slows and shreds everything nearby.
- **Ember Brazier** — lobs fire for splash damage and a lingering burn. The campfire upgrade increases all defense damage.

### Camp upgrades

Reinforce the tent, sharpen Sir Pip's bite, reinforce his armor, or stoke the campfire for more light and defense damage.

## Other controls

| Key | Action |
| --- | --- |
| `Esc` | Pause / close a menu |
| `Backspace` | Skip the tutorial (pause menu only) |
| `M` | Mute / unmute |
| `F` | Toggle fullscreen |
| `Enter` | Start or restart |

## Tests

A headless parity suite covers art bakes, world layout, RNG determinism, movement, gathering, the three tower types, combat, boss summons, dog KO/revive, menus, wave flow, win/lose transitions, save data, particles, collision and the lighting mask.

```bash
./run.sh --headless res://tests/test_runner.tscn
```

The process exits non-zero if any check fails.

## Architecture

The port keeps the original modules' responsibilities but uses idiomatic Godot features where they reduce code:

```
scenes/main.tscn            root scene: Main + the draw layers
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
./run.sh -- --auto-start --resources=999 --build=brazier \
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
