# Sir Rowan — Night Sleep States

Visual evidence for the three Rowan night states.

- **Date**: 2026-11-26
- **Branch**: `agentty/claude-1126-0111`
- **Capture size**: 960x540 px

## State mapping

`r = world.tent.hp / world.tent.maxHp`. The stir threshold is
`_sleep.stir_ratio = 0.5` from `data/rowan_orders.json`.
The derivation is `Rowan.sleep_state(ratio, stir_ratio)`.

| State | Tent HP ratio | Sprite sequence |
|-------|---------------|-----------------|
| Asleep | `r > 0.5` | `ArtLibrary.rowan_frames("asleep")` — `rowan/asleep_0.png` |
| Stirring | `0 < r <= 0.5` | `ArtLibrary.rowan_frames("stirring")` — `rowan/stirring_0.png`, `rowan/stirring_1.png` |
| Roused | `r <= 0` | Manual depiction: `ArtLibrary.rowan_frames("idle")` — `rowan/idle_0.png` |

The roused state has no separate art. At `r <= 0` production sets `stirred =
false`, so `anim_state()` returns `"asleep"`. In cycle 1 the game-over end
screen covers Rowan. From cycle 2 the rewind calls `rowan.reset()` and the day
idle/standing pose shows. The ROUSED column in the image is a manual depiction
of the tent-loss path, and it uses the standing idle art, sequence
`rowan/idle_0.png`. The capture uses the mid-stir frame `stirring_1` at the
deterministic stage clock `time = 3.0` and 5 fps.

## Run command

Run windowed. The headless dummy renderer gives a blank image.

```sh
/Users/krishnu/Developer/project_omirum/tools/Godot.app/Contents/MacOS/Godot \
  --path . res://tests/staging/rowan_sleep_stage.tscn -- \
  --stage-capture=/Users/krishnu/.agentty/worktrees/project_omirum-8c4ae256/claude-1126-0111/production/qa/evidence/sir-rowan-sleep-states/rowan-sleep-states-2026-11-26.png
```

The harness builds a real 960x540 SubViewport: `WorldView` with a night `Game`
(`rowan = null` so the real Rowan is not drawn twice), the three posed frames,
`LightView` with the same `Game` for the night mask, then the labels above the
mask.

## Test suite

`2009 checks, 0 failures` (headless `res://tests/test_runner.tscn`).

## Files

- `tests/staging/rowan_sleep_stage.gd`
- `tests/staging/rowan_sleep_stage.tscn`
- `production/qa/evidence/sir-rowan-sleep-states/rowan-sleep-states-2026-11-26.png`
- `production/qa/evidence/sir-rowan-sleep-states/README.md`
