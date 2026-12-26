# UX Spec: Main menu and first night

> **Status**: Design approved by Krishnu, 2026-12-26. Built, waiting for Krishnu's review
> **Platform**: desktop and browser; mouse and keyboard. Controller in menus only
> **Mock-up**: https://claude.ai/artifact/6DhEAPfBiKnMhGJ6gkT31i
> **Related**: `design/ux/in-game-screens.md`, `design/ux/hud.md`
> **Guide**: player-onboarding, github.com/omer-metin/skills-for-antigravity (Apache 2.0)

## Main menu

The menu is the clearing at night. Pip carries his lantern to the row in focus, so
the first screen already shows the rule of the game: light is what matters.

- **Rows:** Five Nights, The Long Night, Settings, Quit. A browser has no Quit.
- **Start Over** is beside the row in focus when that mode has a saved run. It asks
  on itself. Before, New Game replaced the run without asking.
- **Backdrop:** the towers of the run in focus, except those under the words. On the
  Long Night the fire burns low and more eyes open.
- **Focus** starts on the mode played last.
- **Leaving:** the words fade and Pip runs home, and the game begins in the same view.
  A click skips the run.

## First night

It opens in the dark with one bow standing. A new Five Nights starts this way until
the lesson has been finished or skipped once.

| Step | The problem | The answer | Words, only if needed |
|---|---|---|---|
| light | a spider in the bow's reach, in the dark | send Pip near it | SEND PIP WITH THE LIGHT |
| build | a spider in the north, out of the bow's reach | a second bow | BUILD ON A STUMP |
| lamp | one spider on each path | a lamp for one of them | A LAMP STAYS PUT |
| bark | three Skitterers run for Pip | bark | SPACE TO BARK |

Then the display is complete, all defenses of day 1 are open, and the first of the
three normal waves waits until it is called.

## Rules

1. A picture first: a ring on the ground, a glowing stump, a shut eye over a tower
   that has a spider in reach and cannot see it. Words come after 4 s (1.5 s for the
   bark), at most twice a step, at most five of them.
2. Any solution counts. A step also ends 12 s after its spiders are gone, so
   nothing can get stuck.
3. Lesson spiders stop before the camp and barely hurt Pip.
4. If the tent falls later that night, the wave starts again with the towers and
   embers from before it, 20 embers more and at least 5 of Rowan's sleep. This holds
   only for a run that began with the lesson.
5. Skip is always on the screen and does not ask. It starts day 1 as before.
6. Money is equal: a bow (50), 95 embers and seven spiders worth 35 make the 180
   of a run by day.
7. Nothing is saved until the lesson is over. A replay from the settings never
   touches a saved run and returns to the title.

## Not taught here

Sending Pip after a spider, upgrades, and the defenses that open later. The advice
line and the dawn screen already introduce them.

## Checks

- `tests/lantern_first_night_check.tscn`: five kinds of player finish the lesson,
  retry, skip, replay, and the menu by keyboard.
- `tests/staging/lantern_first_night.tscn`: pictures of every moment.
- Still open: how long it takes a new player. Bots need 18 to 60 seconds.
