# Feature verification — v1.1

## Automated (run from the repo)

```bash
./run.sh --headless res://tests/test_runner.tscn
# 206 checks, 0 failures

./run.sh --headless res://tests/balance_sim.tscn -- --seeds=50
./run.sh --headless res://tests/integration/playthrough_test.gd   # via the suite
```

`tests/integration/playthrough_test.gd` drives a full run through night 5 and
asserts:

- every Rowan order applies (Gather, Fortify, Scout, Rest);
- Scout writes a wave preview and Rest raises max HP;
- nights 1–5 use their data names;
- **spitters** appear, **splitters** appear, **carapaces** appear, **the Widow**
  appears;
- night 5 reaches the win state and Sir Rowan wakes.

Screenshots in `production/qa/evidence/`:

| File | Shows |
|---|---|
| `rowan-day.png` | Rowan in camp during the day |
| `rowan-menu.png` | the four-order panel |
| `night3-spitter.png` | night 3 with a spitter spawned |
| `night5-boss-and-content.png` | "THE WIDOW'S NIGHT" and the boss arrival |
| `lantern-in-build-menu.png` | all four defenses, including Warden's Lantern |
| `dawn-rowan.png` | dawn after a night |
| `epilogue.png` | the night-5 dawn epilogue |
| `foreshadow-night3-v2.png` | the new held-pair-of-eyes foreshadowing |
| `hud-compact-day.png` | compact HUD with the north lane clear |
| `lantern-built.png` | the Warden's Lantern built on a pad |

## Fixes from the first playtest

- Test runs no longer write a save (`SaveGame.suspended`), so a debug or test
  session cannot hand the next session unlimited resources.
- Foreshadowing is a held pair of eyes with a glow, fade and a toast, not 1px
  particles.
- HUD phase/time moved into the left block; the top centre is clear.
- The Lantern draws procedurally; any data-only tower has a fallback.

## Manual run sheet — first tester

Run `./run.sh`. One run, 20–30 minutes. Follow this exactly the first time; it
walks each new feature.

### Day 1
1. Walk to the **north** trees. Hold `E` until wood stops.
2. Walk to **Sir Rowan** (near the fire, pale figure). Press `E`.
3. Choose **GATHER**. Confirm the HUD shows `ROWAN: GATHER`.
4. Gather stone from the **west** rocks, then build an **Arrow Tower** on the
   **north pad** (the pad closest to the top gate). `E` at the pad → option 1.
5. Gather until dusk. Hold `N` to call nightfall early.

### Night 1
6. Stand between the north gate and the tent. Bite with `LMB`, `Q` bark when 3+
   spiders surround you, `R` heal below half health.
7. After the last wave, confirm the dawn banner and salvage toast.

### Day 2
8. Press `E` at Rowan → choose **FORTIFY** if the tent is damaged, otherwise
   **SCOUT**. If you chose Scout, confirm the HUD preview names the next wave.
9. Build a **Bramble Patch** on the **west pad**. Upgrade the Arrow Tower once
   (`E` at its pad → UPGRADE).

### Night 2
10. Watch for **eyes at the treeline** — that is the Widow foreshadowing, not an
    enemy. No action needed.

### Day 3
11. Rowan → **REST** (confirm your max HP rises).
12. Build an **Ember Brazier** on the **east pad**.

### Night 3
13. **Spitters** appear. They are small and stop to attack from range. Kill them
    first; do not let them sit behind crawlers.

### Day 4
14. Rowan → **GATHER**. Build a **Warden's Lantern** on any pad adjacent to two
    towers. Confirm the towers fire faster while inside its glow.

### Night 4
15. **Splitters** appear. When one dies it breaks into two crawlers — expect the
    count to rise, not fall.

### Day 5
16. Rowan → any order. Repair and upgrade everything you can afford.

### Night 5
17. **The Widow** arrives. Bark to interrupt her summons, dash through the brood,
    and keep the tent repaired. Surviving triggers the dawn epilogue: Sir Rowan
    wakes.

### Record
18. Fill `production/qa/playtest-v1.1.md` as tester #1: reached night, quit
    reason, first confusion, one cut, one add.

## What still blocks Story 006

- Four more external testers. Give each `playtest-session-guide.md`, collect the
  notes, and add them to the report.
- No export templates are installed, so testers run from source with `./run.sh`.
  If you need a double-click build, install Godot 4.7 export templates first.

When the report has five rows and a decision, mark story 006 complete:

```text
@story-done production/epics/ember-fang/story-006-playtest.md
```


## Live session (agent-desktop)

Verified in the running game, not just headless:

- title → clean run with 8 wood / 4 stone / 3 berries / 2 herbs;
- Sir Rowan prompt and the four-order panel; Fortify applied;
- camp-upgrades panel;
- build panel listing all four defenses;
- Bramble built on the north pad;
- night 1 start, wave HUD, compact HUD;
- camp-fall screen after a failed night.

Tool note: `agent-desktop` cannot hold keys in stateless mode, so key holds came
from a Swift `CGEvent` helper; `agent-desktop` handled windows, mouse and
observation.


## Playtest fixes (second pass)

| Feedback | Fix |
|---|---|
| Dog stopped moving, bite still worked | `Util.depenetrate` frees an entity already inside a collider; knockback uses `move_circle` |
| Bottom trees not gatherable | Two real nodes hidden behind the ability bar moved to y=214; background trees are decoration only |
| Fallen defense disappeared | Towers break in place; repair costs half of total spend; enemies ignore broken towers |

Evidence: `broken-defense.png`, `broken-repair-menu.png`, `bottom-nodes.png`.
Automated: `tests/unit/feedback_fixes_test.gd`.
