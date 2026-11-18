# Manual test plan — Ember & Fang (Godot 4.7)

Run the automated suite first; it should be green before manual testing:

```bash
godot --headless --path . res://tests/test_runner.tscn   # 240 checks, 0 failures
```

## Debug shortcuts

Jump straight to a state with flags after `--`:

| State | Command |
| --- | --- |
| Title screen | `godot --path .` |
| Day, lots of materials | `… -- --auto-start --resources=999` |
| Pad build/manage menu | `… -- --auto-start --resources=999 --open-menu=pad` |
| Camp upgrade menu | `… -- --auto-start --resources=999 --open-menu=camp` |
| Paused | `… -- --auto-start --paused` |
| Night 1 | `… -- --auto-start --phase=night` |
| Night 3 with a tower | `… -- --auto-start --phase=night --day=3 --resources=999 --build=arrow` |
| Boss night (day 5) | `… -- --auto-start --phase=night --day=5 --resources=999 --build=brazier` |
| Dawn screen | `… -- --auto-start --phase=dawn` |
| Victory screen | `… -- --auto-start --phase=win` |
| Game-over screen | `… -- --auto-start --phase=gameover` |
| First-run tutorial | `… -- --auto-start --tutorial` |
| One dog animation frame | `… -- --auto-start --dog-anim=attack:3` |

`--build` only places one tower on pad 0; build the rest in-game. Night flags show the dusk banner for ~3 seconds — wait it out before judging the HUD.

---

## 1. Launch, window, input

- [ ] Game opens at 1920×1080, content is crisp, not blurry; logical resolution is 960×540 scaled by an integer factor.
- [ ] Resize the window to an awkward size (e.g. 1000×700): game stays integer-scaled/letterboxed, no stretched pixels.
- [ ] `F` toggles fullscreen and back; scaling stays crisp, no crash, game continues.
- [ ] The OS mouse pointer is hidden; the in-game pixel crosshair appears when the pointer is over the game area and disappears outside it.
- [ ] `M` mutes/unmutes all audio; a toast confirms it.
- [ ] Closing the window exits cleanly (no error popup).

## 2. Title screen

- [ ] Title, subtitle, instructions panel, decorative dog and spider all render.
- [ ] “CLICK OR PRESS ENTER” blinks.
- [ ] Pressing `Enter` **or** clicking anywhere starts Day 1.
- [ ] Ambient fireflies/motes drift; the campfire is lit; the treeline has watching eyes that blink.
- [ ] Title screen shows the forest already darkened (night mood) with the fire/tent/dog light areas.

## 3. Movement and collision

- [ ] `WASD` and arrow keys both move Sir Pip; diagonal movement is normalised (not faster diagonally).
- [ ] Sir Pip faces left/right based on aim; he bobs while moving and idles with a slow breathing bob.
- [ ] Footstep dust appears while running.
- [ ] He cannot walk through the tent, campfire, trees, stone nodes or berry bushes.
- [ ] He is stopped by the world bounds (invisible inner rectangle), not by the screen edge.
- [ ] Holding the mouse over a spot aims the bite; moving the mouse alone does not move Sir Pip.

## 4. Interaction and gathering

- [ ] Standing near a tree, rock, bush or herb shows `HOLD E — GATHER …` and a gold progress bar while holding `E`.
- [ ] Wood takes ~1.0 s per charge; stone/berries/herbs take ~0.8 s.
- [ ] Gathering awards the right resource: wood +1, stone +1, berries +2, herbs +1, with a floater (`+1 WOOD`, etc.) and a shake on the node.
- [ ] Moving away or releasing `E` cancels progress.
- [ ] Depleted nodes change appearance: stump, flat rock, empty bush, cut herb.
- [ ] Depleted nodes cannot be gathered until the next morning.
- [ ] The first gather shows the follow-up hint toast about building on glowing pads.
- [ ] With the tutorial active, the bottom-right hint reads `HOLD E AT A TREE, ROCK OR BUSH`, amber ticks mark the nearest node, and the old follow-up toast does not appear.
- [ ] Once the tutorial is finished or skipped, the normal first-gather toast and hint return.
- [ ] Holding `N` during the day shows `CALLING NIGHTFALL...`; at ~1.25 s dusk begins.
- [ ] Standing near a build pad shows `E — BUILD DEFENSE` (or `E — MANAGE DEFENSE` with a tower).
- [ ] Standing near the tent **or** campfire shows `E — CAMP UPGRADES`.
- [ ] When two interaction targets overlap, the nearest one wins.

## 5. Day loop and economy

- [ ] Starting resources are 8 wood, 4 stone, 3 berries, 2 herbs.
- [ ] Day timer starts at 1:12 and counts down; HUD shows `DAY`.
- [ ] The day bar and night progress bar behave (night bar is empty during day).
- [ ] With the day timer about to expire, dusk starts automatically.
- [ ] `Esc` does not stop the day timer unless paused; opening a menu **does** freeze the day timer.
- [ ] Opening a menu does **not** pause the world (see section 13).

## 6. Building, upgrading, repairing, selling

- [ ] At a pad with enough materials, the build menu lists **Arrow Tower**, **Bramble Patch**, **Ember Brazier** with names, descriptions and costs.
- [ ] Costs are shown with icons; unaffordable costs are red and the row is dimmed.
- [ ] Selecting an unaffordable option plays the error sound and shows “NOT ENOUGH MATERIALS”.
- [ ] Building deducts the exact cost, closes the menu, and shows the tower + build particles/ring + `… BUILT` toast.
- [ ] Arrow costs 12 wood/4 stone; Bramble 8 wood/2 herbs; Brazier 6 wood/10 stone/1 herb.
- [ ] During the tutorial's build beat, the Bramble is the only affordable defense; building it completes the beat and returns the bottom-right hint to `HOLD N TO CALL NIGHTFALL`.
- [ ] Re-open the pad: upgrade option appears (level display `LV 1/3`), plus salvage; repair appears only when damaged.
- [ ] Upgrading goes to level 2 then 3, fully repairs the tower, and shows the new level.
- [ ] At max level the upgrade option disappears.
- [ ] Repair costs 4 wood/2 stone and restores 45 structure.
- [ ] Salvage refunds floor(half of everything spent), empties the pad, and shows the salvage toast.
- [ ] A damaged tower shows a small HP bar above it; a full-health tower does not.
- [ ] A tower destroyed by spiders disappears from the pad, spawns debris/ring, shakes the screen, plays the explosion, and shows “A DEFENSE HAS FALLEN!”.
- [ ] Tower stats roughly match: Arrow 70 HP / 9 dmg / 1.15 attacks/s; Bramble 95 HP / slow 0.58; Brazier 80 HP / 10 dmg / splash 22 / burn 3 for 2.2 s.

## 7. Camp upgrades

- [ ] Camp menu is reachable from both the tent and the campfire.
- [ ] Menu offers (as applicable): Patch the Tent, Reinforce Tent, Sharpen the Blade, Reinforce Armor, Stoke the Campfire.
- [ ] Patch costs 5 wood/1 herb, restores 50 tent HP, and only appears when damaged.
- [ ] Reinforce Tent costs 14 wood/6 stone at level 1, then 22 wood/10 stone; adds +40 max HP and fully repairs; max level 3.
- [ ] Sharpen Blade adds +4 bite damage per level; costs 10 stone/4 wood at level 1 (then 18 stone/8 wood).
- [ ] Reinforce Armor adds +18 max HP and damage reduction; costs 8 stone/2 herbs (then 16 stone/2 herbs).
- [ ] Stoke Campfire increases light radius and tower damage by +12% per level; costs 10 wood/4 stone (then 16 wood/8 stone).
- [ ] When everything is maxed/tent full, opening the camp menu shows “THE CAMP IS FULLY UPGRADED”.
- [ ] Menu closes after a successful purchase and rebuilds with updated options/prices; the selection index is preserved where possible.

## 8. Sir Pip combat

- [ ] `LMB`, `J` and `K` all bite; bites hit in a forward arc, with a slash effect and sound.
- [ ] Bite base damage is 9; crit chance is 14% for double damage, with gold `CRIT!` text and sound.
- [ ] Bite applies knockback and can hit multiple enemies in the arc.
- [ ] Biting a rabbit kills it in 2 hits, drops meat, and shows `MEAT!`.
- [ ] `Space` or `Shift` dashes in the movement direction (or aim if standing still), with a blue trail and i-frames.
- [ ] Dash damages enemies it passes through once each; it does not hit the same enemy twice.
- [ ] Dash cooldown is 3.4 s and shows in the HUD ability box.
- [ ] `Q` barks: gold rings, `BORK!`, knockback + stun in a 60 px radius, 10.5 s cooldown.
- [ ] `R` eats a berry: −1 berry, +20 HP, green particles/heal number; at full HP or 0 berries shows the correct toast/error.
- [ ] Taking damage shows a red floater, red flash, knockback, i-frames (brief), shake and hurt sound.
- [ ] Armor upgrades visibly reduce incoming damage.
- [ ] At 0 HP Sir Pip falls, shows the KO toast, lies rotated with dizzy stars, and after 8 s limps back beside the tent at 55% HP with i-frames.
- [ ] During the day, Sir Pip slowly regenerates HP up to his effective max.
- [ ] Weapon upgrades show the small gold/steel blade accent on his sprite.

## 9. Enemies and status effects

- [ ] Four enemy types appear with distinct colors: Crawler (purple), Skitterer (teal), Carapace (steel armor, 3 armor), The Widow (large, dark red, red eyes).
- [ ] Crawler: 30 HP, 7 damage. Skitterer: 18 HP, 5 damage, faster. Carapace: 92 HP, 10 damage, 3 armor. Widow: 460 HP, 20 damage, 4 armor.
- [ ] Enemies spawn at the correct gate with dust and path along their lane toward the tent.
- [ ] Enemies preferentially aggro Sir Pip when close (58 px; boss 72 px), otherwise attack the nearest tower, otherwise follow the lane to the tent.
- [ ] Enemies attack Sir Pip, towers, and the tent with bite effects and screen shake.
- [ ] Enemies separate from each other instead of stacking into one blob.
- [ ] Damage numbers appear for crits and boss hits; enemy hit flash and web particles work.
- [ ] HP bars appear when damaged, and always for Carapaces/bosses.
- [ ] Bramble slow shows blue dots; brazier burn shows orange/ember dots and damage over time.
- [ ] Stun shows spinning gold stars; knockback pushes enemies back.
- [ ] Enemy HP scales up each night (1.16× per night; boss extra 1.1×), speed is capped at +25%, damage grows 5% per night.
- [ ] Kills produce particles/ring, increment the kill stat, and sometimes drop berries/herbs; Carapaces sometimes drop stone.
- [ ] Boss death drops 7 pickups, grants +6 stone/+6 wood/+2 herbs, shows “THE WIDOW IS SLAIN!”, shakes, and plays the dawn sting.

## 10. Towers in combat

- [ ] Arrow towers target the enemy closest to the tent within range, fire visible arrows with a sound, and knock enemies back.
- [ ] Bramble patches pulse and damage/slow **all** enemies in range on their tick.
- [ ] Braziers lob fireballs at the lead enemy; on impact they create a splash ring, damage the area, and apply burn.
- [ ] Burning enemies take damage over time even after leaving the splash.
- [ ] Towers flash when firing.
- [ ] Fire upgrade increases all tower damage (compare brazier/arrow damage before and after Stoke Campfire).
- [ ] Towers are only built on pads; the pad rune/sign disappears when occupied and returns when salvaged/destroyed.

## 11. Night and waves

- [ ] Night starts after dusk with a banner/toast; the HUD shows `NIGHT N`, `WAVE x/3`, and the wave pips.
- [ ] Wave 1 uses north/south gates, wave 2 east/west, wave 3 all gates.
- [ ] Each wave has a banner with the subtitle (e.g. `6 CRAWLERS · 2 SKITTERERS`) and a wave sound.
- [ ] The HUD `x SPIDERS LEFT` count decreases as enemies spawn/die.
- [ ] The night progress bar advances per wave.
- [ ] Between waves, “A MOMENT TO BREATH” and the next-wave subtitle appear, plus the repair/upgrade hint.
- [ ] Night only ends when all three waves and every spawned enemy are dead.
- [ ] On night clear: banners/toast, salvage resources (+wood/+stone/+berries/+herbs), tent repaired by 22, Sir Pip fully healed, and dawn lighting begins.
- [ ] Wave composition scales with day (more crawlers/runners, Carapaces from day 2+).
- [ ] Boss appears in wave 3 of night 5 (and every 5th night); boss spawn shows “THE WIDOW EMERGES FROM THE DEEP WOODS”, boss sound, and shake.
- [ ] While stationary, the boss periodically shows “THE WIDOW CALLS HER BROOD!”, plays the boss sound, and summons 2 weaker crawlers.

## 12. Dawn, next day, victory, defeat

- [ ] Dawn lasts ~5 s, lightens the screen, shows `SUNRISE`, then advances to the next day.
- [ ] Next day: resources regrow, depleted nodes return, rabbits respawn, Sir Pip resets to the tent fully healed, and enemies/projectiles/pickups clear.
- [ ] Toasts confirm regrowth and defenses.
- [ ] Surviving night 5 triggers the victory flow: after dawn, the `SUNRISE` win screen appears with stats (nights survived = 5).
- [ ] Tent reaching 0 HP triggers game over immediately: end screen shows `THE CAMP HAS FALLEN`, correct nights survived (`day − 1`), and stats.
- [ ] `Enter` or a click on either end screen starts a fresh Day 1 run.
- [ ] Pause → `Enter` also restarts the run.

## 13. Menus and pause

- [ ] Menu navigation works with `Up/Down` and `W/S`; wraps around.
- [ ] `1`–`9` select and immediately execute the matching option.
- [ ] `Enter` executes the selected option; `Esc` closes the menu without pausing.
- [ ] Mouse hover highlights rows; clicking executes them.
- [ ] While a menu is open, Sir Pip cannot move/bite; the world still runs (enemies can damage the tent/Sir Pip, timers freeze only for day/dusk).
- [ ] Opening a menu at night and waiting results in tent damage continuing.
- [ ] Pause (`Esc`) shows the pause panel; world simulation freezes, but particles/flames/ambient animation continue.
- [ ] While paused: `M` mutes, `F` fullscreen works, `Enter` restarts, `Esc` resumes.
- [ ] With the tutorial active, the pause panel offers `BACKSPACE SKIP TUTORIAL`; skipping hides the hint and marker, shows `TUTORIAL SKIPPED`, and writes `tutorial_done=true`.
- [ ] Pause overlay is drawn above the HUD/menus.

## 14. HUD and feedback

- [ ] Left panel: Sir Pip name, `current/max` HP (green→gold→red thresholds), tent bar.
- [ ] Center panel: sun/moon icon, `DAY` with timer, `DUSK`, `NIGHT N` with wave count, `SUNRISE`, or `DAWN`.
- [ ] Right panel: wood/stone/berries/herbs icons and exact amounts.
- [ ] Ability box: Bite/Dash/Bark/Eat labels, cooldown countdown overlay and dimming, `xN` berry count, separators.
- [ ] Bottom-right contextual hint changes (`HOLD E TO GATHER`, `NIGHTFALL IS CLOSE`, `HOLD N TO CALL NIGHT EARLY`, `STOP THEM BEFORE THE TENT`).
- [ ] Prompt panel appears for interactions with the correct text/color and progress bar.
- [ ] Toasts appear at the bottom center, fade in/out, and only the last 3 are shown (max 5 stored).
- [ ] Banners fade in/out with gold rules; large title + subtitle.
- [ ] Wave pips fill as waves start.
- [ ] All text is crisp at 1×/2×/5× scales (title, menu headers, numbers).

## 15. Pickups, rabbits, ambient

- [ ] Pickups bob above the ground and can be collected by walking over them.
- [ ] Berry/herb/stone pickups add the resource with the right floater; meat heals 20.
- [ ] Pickups expire after their lifetime and disappear.
- [ ] Rabbits wander, hop, flee from Sir Pip, return to their home area, and have a white hurt flash.
- [ ] Killed rabbits respawn after ~22 s; all rabbits reset each morning.
- [ ] Campfire embers rise, daytime leaf motes fall, and night fireflies drift.

## 16. Lighting and visual effects

- [ ] Day: no darkness overlay.
- [ ] Dusk: darkness ramps up; towers emit purple rings when dusk starts.
- [ ] Night: dark overlay with warm light holes around the campfire, tent, Sir Pip, braziers, and herbs.
- [ ] Fire/brazier light flickers; the tent and clearing are visible; the treeline eyes blink.
- [ ] Dawn: darkness fades out over ~5 s.
- [ ] Screen shake occurs on hits, dash, bark, tower destruction, boss actions, and game over.
- [ ] Scanlines are visible as subtle 1-px dark lines every 3 rows across the whole screen.
- [ ] Title/end screens have a vignette; menus dim the world behind them.
- [ ] No graphical artifacts at screen edges during shake (brief dark edge is acceptable).
- [ ] No sprites use smoothing; everything is nearest-neighbor and pixel-snapped.

## 17. Audio

- [ ] Ambient wind bed loops quietly.
- [ ] Music: soft pad + occasional plucks; night music is slightly quieter/darker; no clicks or dropouts over several minutes.
- [ ] Crickets chirp at night with varied pitch.
- [ ] Each action triggers its sound: bite, bite hit, crit, hurt, gather, pickup, build, upgrade, dash, bark, arrow, fire, explode, wave, dawn, lose, UI, error, boss.
- [ ] `M` mutes everything instantly and restores it.
- [ ] No audio starts blaring before the title; volume is ambient, not piercing.

## 18. Save data

- [ ] Win a run (or reach night 5) and check `emberfang.cfg` is written:
  - macOS: `~/Library/Application Support/Godot/app_userdata/Ember & Fang/emberfang.cfg`
  - Linux: `~/.local/share/godot/app_userdata/Ember & Fang/emberfang.cfg`
  - Windows: `%APPDATA%\Godot\app_userdata\Ember & Fang\emberfang.cfg`
- [ ] The `best` value is ≥5; restarting the game does not erase it.
- [ ] `tutorial_done=true` is written when the tutorial finishes or is skipped; a save with a recorded `best` but no key defaults to done.
- [ ] For a clean check, note or move the existing file aside first — the automated suite snapshots and restores `best`, but an older test run may already have set it to 5.
- [ ] (Matches the web build: the best value is not shown on screen.)

## 19. Performance and stability

- [ ] Holds ~60 FPS in all states (title, day, night with 30+ enemies, menus, end screens); no stutter when waves spawn or towers fire.
- [ ] A full 5-night run completes without crashes, stuck states, NaN positions, or enemies frozen off-screen.
- [ ] Alt-tab away for 10+ seconds and return: no giant time jump, no physics explosion.
- [ ] Pause/unpause repeatedly during combat: no duplicated projectiles or double attacks.
- [ ] Open and close menus rapidly: no stuck menu, no duplicate towers or double charges.

## 20. End-to-end acceptance run (no debug flags)

1. Start from the title with no tutorial flag saved; follow the four tutorial beats (gather, build the Bramble, call nightfall, bite a spider), then confirm the hint does not return on the next run.
2. Start from the title; play Day 1: gather at least one of every resource, build one Arrow Tower, buy one camp upgrade, hunt a rabbit, eat a berry, dash, bark, crit a spider.
3. Let nightfall come naturally; survive all 3 waves using at least two tower types and Sir Pip.
4. Confirm dawn salvage, regrowth, and that depleted nodes return.
5. Repeat until night 5, confirm the boss appears in wave 3, kill it, and confirm the victory screen.
6. Start a second run, deliberately let the tent fall, and confirm the game-over screen and restart.

That run touches essentially every mechanic in one playthrough.

---

# Appendix — automated coverage vs. this plan

**Short answer: no, not every point is automated.** The 240-check suite covers the headless **logic/data/state** layer. Presentation, input wiring, UI navigation, audio quality, and several edge paths are manual-only or only partially asserted.

| Plan section | Automated? | What the suite actually covers | Left for manual |
| --- | --- | --- | --- |
| 1. Launch/window/input | No | — | window scaling, fullscreen, hidden cursor, key bindings |
| 2. Title screen | Partial | Game starts in `title` phase | rendering, blink, Enter/click start, decorations |
| 3. Movement/collision | Partial | Right movement, rect blocking, bounds clamp, `circle_rect` | WASD/arrow input, aim/facing, bob, dust, per-object colliders |
| 4. Interaction/gathering | Partial | One wood harvest (charges, resource, stat) | stone/berries/herbs, durations, cancel, depleted visuals, prompts, `N`, priority |
| Tutorial (first run) | Partial | Four beats advance, target resolves, completion persists, no repeat | hint/marker rendering, skip from pause, no-repeat across a real relaunch |
| 5. Day loop/economy | Partial | Day-1 start resources, dawn→day 2, node regrow | 72 s timer, automatic day→dusk, menu timer freeze, HUD bars |
| 6. Build/upgrade/repair/sell | Partial | Builds all 3 towers, upgrade to 2, salvage, menu open via `E` | repair, level 3/max, exact costs, unaffordable path, tower destruction, HP bar, flash |
| 7. Camp upgrades | Partial | Tent reinforce, weapon sharpen | tent patch, armor, fire, maxed toast, costs, index preservation |
| 8. Sir Pip combat | Partial | Bite damage/knockback, bark stun/damage, berry heal, dash i-frames/damage, KO/revive | crits, multi-hit arc, rabbit hunt, armor reduction, regen, visuals, cooldown displays |
| 9. Enemies/statuses | Partial | HP scaling, wave spawn, boss brood summon | per-type stats, targeting/AI, attacks on dog/tower/tent, separation, slow/burn/stun visuals, drops, boss death |
| 10. Towers in combat | Partial | Arrow fires/hits, bramble slow/damage | brazier splash/burn, target preference, knockback, fire multiplier, destruction, HP bar |
| 11. Night/waves | Partial | 3 waves, wave 1 composition/spawn, finish→dawn, dusk→night | wave 2/3 gates, scaling composition, intermission, banners/pips, spiders-left, boss spawn |
| 12. Dawn/victory/defeat | Partial | Phase transitions, regrow, victory flag, save best, tent→game over | end-screen stats/rendering, full 5-night run, restart paths |
| 13. Menus/pause | Partial | Pad menu opens, option execution | key/digit/mouse navigation, pause, menus-not-pausing-world, day timer freeze, repair |
| 14. HUD/feedback | No | — | all HUD layout, prompts, toasts, banners, pips, text crispness |
| 15. Pickups/rabbits/ambient | Partial | Berry pickup collected; particles/floaters expire | pickup expiry, meat heal, rabbit AI/respawn, ambient particles |
| 16. Lighting/effects | Partial | Light-mask math, glow/vignette existence, bake determinism | actual rendered lighting transitions, shake, scanlines, screen-edge artifacts |
| 17. Audio | Partial | SFX synthesis non-silent, music object exists, bus mute | audible quality/volume, per-action mapping, day/night music, cricket timing |
| 18. Save | Partial | In-process write/read of `best` and `tutorial_done` | persistence across process restart, real win path, file location |
| 19. Performance/stability | Partial | 150 s multi-day simulation stays finite and reaches night/dawn/day 2 | FPS, alt-tab, rapid pause/menu stress, full 5-night stability |
| 20. End-to-end acceptance | No | — | the entire 5-night playthrough |

## 21. Sir Pip animation set

`--dog-anim=STATE:FRAME` freezes one frame: `idle`, `run`, `attack`, `hurt`,
`bark`, `eat`, `ko`.

- [ ] Bite (LMB): the six-frame sword strike plays. The blade clears both ears, the buckler stays gold, and no frame shows red.
- [ ] Hurt: a hit plays the four-frame stagger, then returns to idle or run. The response is a white flash, not a red tint.
- [ ] Bark (Q): the head lifts and the jaw opens. The sonic pixels, ring and `BORK!` still appear.
- [ ] Eat (R): the dog dips its head. A refused press (no berry, cooldown, full health) plays no animation.
- [ ] KO: the dog collapses upright over six frames, lies with the sword and buckler on the ground, and three stars orbit. He stands at the tent after 8 seconds.
- [ ] Pause during idle: the dog stops breathing, and the frame holds.
- [ ] Face left and right: the attack and bark read in both directions.
- [ ] The weapon-tier pip does not draw over an action frame.

---

## What this means in practice

- **Must run manually:** sections 1, 2, 14, 20, and the visual/audio halves of 16–17.
- **Run the suite + spot-check manually:** sections 3–13 and 15 (the logic is guarded, the presentation is not).
- **Highest-value manual checks:** full 5-night run (section 20), menus/pause timing (13), tower repair/destruction (6/10), and audio (17).
