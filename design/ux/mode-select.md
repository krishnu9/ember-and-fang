# UX Spec: Choosing a Mode

> **Status**: Approved by the user, 2026-12-23
> **Last Updated**: 2026-12-23
> **Platform**: desktop and browser; keyboard and mouse
> **Related**: `design/gdd/endless-run-rules.md`, `design/art/art-bible.md`
> **Direction**: creative-director and art-director review, 2026-12-23

## 1. Recommendation

Put both modes on the title screen as two rows. No extra screen, no unlock.

```
                 EMBER & FANG
             A KNIGHT'S BEST FRIEND

          (camp, tent and fire, as today)

  > [ DAY BY DAY                    CONTINUE ]
    [                        NIGHT 3 CYCLE 1 ]

    [ THE LONG NIGHT                 NEW RUN ]
    [                           BEST WAVE 12 ]

     BUILD BY DAY. HOLD BY NIGHT. START HERE.
      W/S CHOOSE - ENTER START - E NEW RUN
```

| Mode | Line shown when highlighted | The promise |
|---|---|---|
| **DAY BY DAY** (today's game) | BUILD BY DAY. HOLD BY NIGHT. START HERE. | Dawn always comes, and you use it to build a better camp |
| **THE LONG NIGHT** | NO DAWN. NO REWIND. HOW MANY WAVES? | Dawn never comes, so how long can your camp hold? |

**Why not "Cycles" and "Endless"?** Today's mode also never ends, so "endless"
would not tell the two apart. "The Five Nights" has the same problem: it promises
an ending the mode does not have. What differs is whether morning comes.

**Alternatives considered**

| Option | Why not |
|---|---|
| Unlock The Long Night after night 5 | The game's pillars rule out unlocks between sessions. "START HERE" guides newcomers instead |
| A separate mode screen | One more screen for a two-way choice |
| Ask inside a run ("stay for the night?") | Mixes two saves and two scores; hides the mode |

## 2. Behaviour

- **Default row:** Day by Day on a first launch, then whichever was played last.
  "START HERE" disappears once the tutorial is done.
- **Keyboard:** W/S or arrows move; Enter continues that mode's run, or starts one.
- **Mouse:** hover moves the same highlight; clicking a row starts it. Clicking
  elsewhere does nothing (today any click starts the game).
- **E, new run:** affects the highlighted row only. With a saved run, the first
  press changes the status to "E AGAIN TO WIPE" for 3 s; the second press wipes.
- **Unreadable save:** status reads "SAVE UNREADABLE". Enter does nothing; E twice
  starts over.
- **Background:** the same for both rows.

## 3. Getting back to the title

There is no way back to the title today, so changing mode would mean restarting
the game. Two additions:

- **Pause:** "T TITLE SCREEN". During a watch it adds "YOU WILL RETURN TO YOUR
  LAST CAMP". Before the first camp there is no save, so it says "THIS RUN WILL BE
  LOST" and needs a second press.
- **Game over:** "ENTER TRY AGAIN" restarts the same mode; "ESC TITLE".

Pause also has "ENTER RESTART RUN", which wipes a run on one press. In The Long
Night it asks for a second press. Day by Day gets
the same guard (approved 2026-12-23).

## 4. Layout (480x270)

- **Rows:** `Rect(90,170,300,26)` and `Rect(90,200,300,26)`. Name at x=108, scale
  2. Status right-aligned at x=382, two lines, at most 16 characters each.
- **Selected row:** chevron at x=96, a second border line and a solid panel, then
  `cream` text and a `gold2` rule. The first three read without colour.
- **Unselected row:** no chevron, single border, `cream3` text.
- **Description** at y=232. **Keys** at y=250.
- **Removed from the title:** "CLICK OR PRESS ENTER", the Rowan line, "SURVIVE 5
  NIGHTS" and the controls panel. The controls move to the pause screen. The
  tutorial does not teach dash, bark or eating, but the HUD already shows those keys.

## 5. The Long Night's HUD

| Element | Change |
|---|---|
| Wave number | Largest number on the HUD (scale 2), `cream`, in the top-left panel |
| Record | "BEST 12" beside it; "NEW BEST" once passed |
| Bar | Five segments: waves until camp |
| Cycle line and centre pips | Hidden in this mode |
| In camp | "CLEARED 12" and "MAKE CAMP"; hint "HOLD N TO END CAMP" |

The older concept asked for the *brightest* element. That would compete with the
fire and the dog, so it is now the *largest*.

## 6. Showing a night that goes on

- **Darkness** follows the five campaign values (0.78 to 0.86), one step per camp,
  and holds from the fifth watch. It never changes during a watch.
- **Treeline eyes:** a pair is added per camp, up to the seven that exist.
- **Fire, dog light and spider outlines never change**, so spiders stay as easy
  to spot on wave 40 as on wave 1.
- **Camp** is lighter (0.55) with low mist, no eyes and no gold light, so it reads
  as neither day nor dusk nor combat. It cuts in and out in one step.

## 7. End screen

The panel moves to the right (`Rect(262,76,200,108)`) so the fallen camp stays
visible. The fire is out.

```
            THE CAMP HAS FALLEN
      WAVE 13 - A SPLITTER BROKE THE TENT
                         WAVES CLEARED
                              12   NEW BEST
                         BEST            12
                         SPIDERS SLAIN  148
                         DEFENSES BUILT   5
              ENTER TRY AGAIN
                 ESC TITLE
```

The cause line needs the game to remember what last hit the tent.

## 8. Accessibility

- No state depends on colour alone.
- No blinking text on the title.
- Every screen works by keyboard alone. The mouse can choose and start a mode;
  pausing, wiping a run and ending camp need keys, as today.

## 9. Acceptance Criteria

1. With both saves present, each row shows its own status and loads its own run.
2. One press of E never deletes anything.
3. A click outside the rows does nothing.
4. The selected row is identifiable in a greyscale screenshot.
5. Every text line fits its box with "NIGHT 5 CYCLE 12" and "BEST WAVE 999".
6. From any state, the player can reach the title and start the other mode
   without restarting the game.
7. Screenshots are kept for title (each row), waves 1 and 13, camp and game over.
