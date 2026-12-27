# UX Spec: In-game screens

> **Status**: Built, waiting for Krishnu's review
> **Author**: ux-design, for Krishnu
> **Last Updated**: 2026-12-26
> **Journey Phase(s)**: every run; no journey map exists
> **Platform Target**: desktop and browser; mouse, keyboard. Controller in menus only
> **Template**: UX Spec

One spec for the build panel, pause, settings, dawn, camp gift, victory and
defeat, because they share every rule. The title and the first night have their own.

## Purpose & Player Need

| Screen | The player arrives wanting to |
|---|---|
| Build panel | know what fits here, what it does and whether they can pay |
| Tower panel | know what the next level brings before paying |
| Pause | breathe, look up a control, or leave without losing work |
| Settings | make it quieter, or stop the shaking |
| Dawn | hear how the night went and choose a trick |
| Camp gift | choose, or decide to choose later |
| Defeat | understand what got through and try again at once |
| Victory | enjoy it |

## Player Context on Arrival

Dawn, victory and defeat open by themselves in the middle of clicking and barking.
So their choices appear 0.9 s after the news, and no click or bark can pick one
by accident. The rest are opened on purpose and answer at once.

## Navigation Position

Game → build or tower panel. Game → pause → settings. Title → settings.
Fire at camp, or BREAK CAMP with the gift still there → gift. Night → dawn → day, or night → victory or defeat → title.

## Entry & Exit Points

| Screen | Opens | Closes |
|---|---|---|
| Build, tower | Click a stump or tower | Build, sell, Escape, right click, or any click outside, which still gives its order |
| Pause | Escape, II | RESUME, Escape |
| Settings | Pause, title | BACK, Escape: always one step back |
| Dawn | Night survived | By choosing. Escape opens pause, and dawn is saved |
| Gift | Click the gift | Choose, NOT YET, Escape |
| Victory, defeat | The night ends | Play again, or TITLE |

Leaving by day, at dawn or at camp saves everything, and so does closing the window. Leaving at night goes back to
nightfall or the last camp, says so, and asks once more on the same button.

## Layout Specification

One window in the middle, 94% dark, the clearing dimmed around it. Title, facts,
choices, then the way out. One gold button per screen.

```
+--------------------------------------------+   +-----------------------------+
|       DAWN. ROWAN STIRRED, BUT SLEPT.      |   | [arrow][brazier][bramble][] |
|     3 GOT THROUGH.  +100 EMBERS, +3 SLEEP  |   | [DAY 2][DAY 3 ][DAY 4  ][] |
|  [ picture ]   [ picture ]   [ picture ]   |   | BRAZIER       NEED 40 MORE  |
|  [ name    ]   [ name    ]   [ name    ]   |   | FIRE SPLASH, BURNS ARMOUR   |
|  NEW TODAY: OWL ROOST                      |   +-----------------------------+
+--------------------------------------------+
```

The build panel goes below the stump, else above, else beside it; never over it.
It takes any number of defenses, four to a row, from `data/lantern.json`.

## States & Variants

| State | What changes |
|---|---|
| Too few embers | Card dims, price turns grey, NEED 40 MORE |
| Not open yet | Shadow picture and DAY 3 or CAMP 2; its description can still be read |
| Top level | Button reads TOP LEVEL, and the description replaces NEXT |
| Nothing got through | "ROWAN SLEPT THROUGH IT" |
| No tricks learned | PIP KNOWS: NO TRICKS YET |
| No saved run after defeat | PLAY AGAIN replaces TRY DAY 3 AGAIN |
| No saved settings, or a broken file | The defaults |

Nothing loads, so there is no loading state.

## Interaction Map

| Action | Mouse | Keys | Controller |
|---|---|---|---|
| Move focus | Point | Arrows, WASD | D-pad, stick |
| Choose | Click | Enter, Space | A |
| Back | Right click closes panels | Escape | B |
| Change a setting | Click a step | Left, right | Left, right |

With the build panel open, Space still barks: the night does not wait. At dawn Space
does nothing, because it is most likely a late bark, and no trick starts in focus. The focused
item has a bright edge and, on buttons, cards and settings, a small lantern.

## Data Requirements

All read from `LanternGame`. Two facts were added to it: `leaked` (spiders through
since nightfall or camp, by path) and `healed` (sleep the last dawn gave back).
The UI writes only `settings`, through `LanternSave`.

## Events Fired

No analytics. `LanternUI.leaving` is emitted before a run is dropped, so
`lantern_main.gd` can save it.

## Transitions & Animations

The dimming takes 0.2 s. Dawn and endings hold their choices for 0.9 s. Nothing slides.

## Input Method Completeness Checklist

- [x] Every item can be reached with the keys, and something is always in focus except at dawn
- [x] Focus cannot leave the open screen
- [x] Escape goes back one step everywhere except where a choice is required
- [ ] Sending Pip and picking a stump need a mouse

## Accessibility

Standard tier, assumed. Text is on a dark window, 4.5:1 or better. Focus is an edge
and a shape. No choice is timed, except the 3 s in which a second press confirms.

## Localization Considerations

Text is English in code, as in the rest of the game. Tightest: trick lines 16
characters, tower descriptions 36, buttons about 20.

## Acceptance Criteria

- [ ] Any screen opens within one frame, and its choices within 0.9 s
- [ ] Pressing Space as dawn breaks does not teach a trick
- [ ] Leaving by day and continuing brings back what was built that day
- [ ] LEAVE at night, START OVER, and SELL at night each need two presses
- [ ] The panel for each of the 11 stumps is fully visible and does not cover its stump
- [ ] Settings are kept after closing the game
- [ ] Every menu can be used from start to finish without a mouse

`tests/lantern_screens_check.tscn` checks most of these.

## Open Questions

- "THEY WOKE ROWAN" still shows him asleep: he is painted into the clearing. He needs a sprite.
