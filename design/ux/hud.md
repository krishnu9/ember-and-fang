# HUD Design

> **Status**: Built, waiting for Krishnu's review
> **Author**: ux-design, for Krishnu
> **Last Updated**: 2026-12-26
> **Platform Targets**: desktop and browser; mouse and keyboard. A controller works in menus only
> **Accessibility Tier**: Standard, assumed. No tier is committed in `design/accessibility-requirements.md`
> **Style**: `scripts/lantern/lantern_style.gd`
> **Template**: HUD Design

## HUD Philosophy

Adaptive. The night is the game, so the display stays at the edges and speaks up
only when something changes. An element earns its place when it changes the next
click. When in doubt, hide it behind a hover.

## Information Architecture

| Information | Shown | Why |
|---|---|---|
| Embers | Always | Every build and upgrade depends on it |
| Rowan's sleep (10) | Always | The way to lose |
| Night, wave, next camp | Always | How long the defense must hold |
| Bark: ready, or seconds left | At night | The only cooldown the player manages |
| Next wave, by path | Before a wave | A defense is planned against a shown threat |
| Spider names in that wave | Hover | Pictures are enough once learned |
| What Rowan's bar means | Hover | Needed once |
| Pip's health | When hurt, over Pip | He is where the eyes are |
| Tower in trouble | A sign over the tower | From the readable-nights pass, unchanged |
| Reach | Hover or open panel | Only matters while choosing |
| Tricks Pip knows | Pause menu | Never changes a click at night |

## Layout Zones

```
[embers | ROWAN ||||||||||]   [north wave v]        [NIGHT 2  WAVE 1 OF 3][II]
[west wave >]

                         the clearing, kept free

[BARK ]              [one line of advice, on a plate]          [START NIGHT]
```

14 px margin on every side of 960x540. Nothing sits on a build spot. Tall towers on the top left stump reach the purse plate.

## HUD Element Specifications

| Element | Form | Changes |
|---|---|---|
| Purse | Ember picture and number | At once |
| Rowan | Word and ten marks; a lost mark is hollow | Flashes on a loss. At 3 or fewer the word becomes WAKING, in red |
| Clock | Words on a plate | On each wave |
| Wave plate | Spider picture and count, with an arrow along the path | Gone once the wave walks |
| Bark | Gold when ready; otherwise the seconds left and a filling line | PIP DOWN and his seconds while he is out |
| Advice | Cream words on a plate, two or three lines at most | One thing at a time; a new defense goes above it in gold |

## HUD States by Gameplay Context

| Context | Shown |
|---|---|
| Day | Purse, Rowan, clock, wave plates, advice, START NIGHT |
| Night, between waves | The same, with BARK, and NEXT WAVE in place of START NIGHT |
| Night, wave walking | Purse, Rowan, clock, BARK, advice |
| Camp | As day, with the gift at the fire and BREAK CAMP |
| Menu open | Everything dimmed and dead to the mouse |
| Won or lost | Nothing |
| Dialogue | The game has none |

## Information Hierarchy

MUST KEEP: Rowan, embers, BARK. SHOULD KEEP: clock, wave plates. CAN HIDE: advice.

## Visual Budget

Six elements at most, 12% of the screen at night. The middle 40% stays free
unless the build panel is open. Advice is dropped first.

## Feedback & Notification Systems

| Notice | Where | Time | Two at once |
|---|---|---|---|
| WEBBED, SMOTHERED, RELIT, +5 | Over the thing itself | 1 to 1.6 s | Each has its own place |
| Rowan loses sleep | His marks flash, the screen shakes | 0.5 s | They merge |
| Advice | Bottom plate | While true | The first that applies wins |

## Platform Adaptation

The game draws a fixed 960x540 picture scaled in whole steps, with bars around it
on other shapes. One layout serves every window.

## Accessibility

- Nothing is told by colour alone: hollow marks, words, arrows and signs back it up.
- Pip's bar is blue and spiders' bars are red, which red-green colour blindness keeps apart.
- The smallest text that must be read is 14 px, 28 px in a 1080p window.
- SCREEN SHAKE can be turned off.

## Tuning Knobs

`WAKING` at 3 marks. Advice width 572. Volumes start at 8 of 10, the original mix.

## Acceptance Criteria

- [ ] At 1920x1080 and 960x540, no element is cut off or covers another
- [ ] With 3 marks left, the word WAKING shows
- [ ] BARK shows seconds until it is ready, then turns gold
- [ ] Advice never runs under START NIGHT or BARK
- [ ] Hovering a wave plate names its spiders and its path
- [ ] Between waves, the only gold button is BARK, and only when it is ready

## Open Questions

- Which accessibility tier does Krishnu want? `/ux-design accessibility` records it.
- There is no player journey map; the arrival moods here are assumptions.
