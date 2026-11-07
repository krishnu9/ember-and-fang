# Ember & Fang

A hand-drawn pixel-art tower defense game about a small dog knight defending his sleeping human's camp from nightly spider hordes in an enchanted forest.

> Sir Rowan sleeps. Sir Pip must hold the camp till dawn.

Everything — sprites, props, lighting, UI font, music and sound — is generated in code. There are no image or audio assets and no build step.

## Run it

Requires Node.js 18+.

```bash
npm start
```

Then open <http://localhost:5173>.

Use `PORT=8080 npm start` to serve on a different port.

## How to play

You survive **5 nights**. Each day you gather and fortify; each night three waves of spiders crawl out of the treeline toward the tent. If the tent falls, the run ends.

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
| `LMB` / `J` | Bite (auto-targets the nearest spider, can crit) |
| `Space` | Dash — a burst of speed with a damaging pass |
| `Q` | Bark — knockback and stun in a cone |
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
| `M` | Mute / unmute |
| `F` | Toggle fullscreen |
| `Enter` | Start or restart |

## Technical notes

- Zero dependencies. A tiny static file server (`serve.js`) plus HTML5 Canvas 2D and ES modules.
- Fixed logical resolution of **480×270**, scaled to the window with nearest-neighbour (`image-rendering: pixelated`) and optional scanlines.
- Art is drawn procedurally with a shared palette in `src/palette.js`; the 5×7 bitmap font is in `src/font.js`.
- Audio is procedural WebAudio (SFX, ambient pad, adaptive night music, crickets) and starts on first input.
- Night lighting is a darkness layer punched with warm light holes for the campfire, tent lantern and braziers.

### Project layout

```
index.html        page shell and canvas
style.css         page framing, pixel scaling, scanlines
serve.js          dependency-free static server
src/main.js       bootstrap, resize, RAF loop, fullscreen
src/game.js       state machine, phases, menus, interaction, lighting
src/world.js      camp layout, lanes, resource nodes, pre-rendered background
src/player.js     Sir Pip movement, bite, dash, bark, berries, KO
src/enemies.js    spider types, pathing, attacks, damage, drops
src/towers.js     tower stats, building, upgrades, targeting, projectiles
src/waves.js      wave composition and the wave state machine
src/art.js        every sprite, prop, tower and icon
src/ui.js         HUD, menus, title, game-over and victory screens
src/particles.js  particles, floaters, rings, slashes, ambient weather
src/audio.js      procedural SFX and music
src/input.js      keyboard/mouse input and frame edge detection
src/font.js       bitmap font and glyph normalisation
src/util.js       math helpers and seeded RNG
src/palette.js    shared colour palette
```

### Debugging

`window.__game` exposes the running `Game` instance in the browser console. Useful for testing:

```js
__game.startRun();
__game.beginDusk();
__game.beginNight();
__game.nightCleared();
__game.finishDawn();
__game.resources.wood = 999;
```

## Credits

Design, code and procedural pixel art by the project authors. Inspired by the bond between a good dog and a very sleepy knight.
