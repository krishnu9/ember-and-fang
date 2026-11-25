# GDD: Sir Rowan — The Stake

> **Status**: Draft — revised 2026-11-26 to close the four review blockers
> **Created**: 2026-11-25
> **Source Concept**: `design/gdd/game-concept.md`
> **Systems Index**: 18 Sir Rowan
> **Workflow tier**: `standard` — Overview, Detailed Rules, Formulas, Edge Cases,
> Dependencies, Acceptance Criteria, plus Tuning Knobs because the thresholds are numeric.

---

## 1. Overview

Sir Rowan is the sleeping human. His body shows the tent's health through the night.
He has three sleep states: asleep, stirring and roused. The state is a pure function of
the tent HP ratio. The rework adds feedback only. It adds no rule and no penalty.

**Scope.** This GDD covers the night sleep states only. The four day orders (gather,
fortify, scout, rest) keep their current rules. See `data/rowan_orders.json`.

**Design intent.** The loss becomes a person, not a bar. Pillar 1 (readable night
pressure) and the core fantasy both gain.

---

## 2. Detailed Rules

1. **State source.** During `night` only, the game computes the ratio
   `r = world.tent.hp / world.tent.maxHp` and sets Rowan's sleep state from it.
   The state starts at `begin_night()` and ends at `night_cleared()`. The dusk phase
   is excluded: Rowan may still walk or work there.
2. **Three states.**
   - `r > SLEEP_THRESHOLD` gives `asleep`.
   - `0 < r <= SLEEP_THRESHOLD` gives `stirring`.
   - `r <= 0` gives `roused`.
3. **Derived, not persisted.** `game.gd` calls `rowan.set_stirred(flag)` after
   `begin_night()` and after each tent damage, with `flag = (r <= SLEEP_THRESHOLD)`.
   `Rowan.anim_state()` returns `stirring` when `state == "asleep"` and the flag is true.
   The save writes `state` only (`save_game.gd:101`). The flag is false on load and the
   first night frame recomputes it. A repair above the threshold clears the flag on the
   next frame.
4. **Day orders are untouched.** During `day`, the current order system sets Rowan's
   state (`idle`, `walking`, `working`). At `begin_night()` he lies down at `HOME`.
5. **Settling actions.** The dawn repair (`game.gd`, `+22 HP`) and the fortify order
   both raise `r`. One or both must raise `r` above `SLEEP_THRESHOLD` to settle him
   before the next night. No new repair action exists.
6. **Roused is the loss moment.** `r <= 0` is the existing tent-loss path, and Rowan's
   frame shows `roused`. The name `awake` stays with `Rowan.wake()` and its existing
   `anim_state()` mapping; the loss state is `roused`. Cycle 1 ends the run. From cycle
   2 the run rewinds to the dawn checkpoint. This GDD does not change that path.
7. **Animation names.** `Rowan.anim_state()` returns `asleep`, `stirring` or `roused`.
   The renderer asks `ArtLibrary.rowan_frames()` for that name. The files are
   `assets/sprites/rowan/stirring_0.png` and `stirring_1.png`. Both exist and are
   imported.
8. **Fallback.** A missing `stirring` frame set falls back to the procedural draw in
   `world_view.gd`. The fallback draws the `asleep` pose. The suite must stay green
   while the art does not exist.
9. **Readability.** The stirring pose must read as a black silhouette at 960×540 in the
   night grade. See Art Bible pillar: silhouette first.
10. **No penalty.** `stirring` changes no stat, no wave, no payout and no timer.

---

## 3. Formulas

### Ratio

```text
r = tent.hp / tent.maxHp
```

- `tent.hp` starts at `TENT_MAX_HP = 130.0` (`world_layout.gd:19`).
- `tent.maxHp = 130.0 + 40.0 * upgrades["tent"]` (`game.gd:1302`).
- Range: `0.0` to `1.0`. The ratio floats, so an upgraded tent keeps the same feel.

### Sleep state

```text
sleep_state(r):
    if r <= 0.0:            return "roused"
    if r <= SLEEP_THRESHOLD: return "stirring"
    return "asleep"
```

- `SLEEP_THRESHOLD = 0.5`, read from `data/rowan_orders.json` as `_sleep.stir_ratio`.
  The underscore prefix marks a settings block, not an order.
- `_validate_rowan()` (`game_data.gd:203`) treats every top-level key as an order and
  requires `label` and `target`. It must skip keys that start with `_`. That is the
  one code change this data placement needs.
- Value range: `0.2` to `0.8`. Below `0.2` the state rarely fires. Above `0.8` the
  state fires on light damage and loses meaning.

### Example calculations

| Tent state | `hp` | `maxHp` | `r` | State |
| --- | --- | --- | --- | --- |
| Healthy, tent tier 0 | 130 | 130 | 1.00 | asleep |
| Half, tent tier 0 | 65 | 130 | 0.50 | stirring |
| Low, tent tier 0 | 20 | 130 | 0.15 | stirring |
| Healthy, tent tier 2 | 210 | 210 | 1.00 | asleep |
| Half, tent tier 2 | 105 | 210 | 0.50 | stirring |
| Fallen | 0 | 130 | 0.00 | roused |

### Settle check

```text
settled = (tent.hp / tent.maxHp) > SLEEP_THRESHOLD
```

Fortify pays `roundi(15 * ROWAN_MULT[streak])` HP at dusk (`game.gd:1928`). Dawn pays
`+22 HP`. At tent tier 0 with `hp = 65`, fortify at full multiplier gives `r = 0.62`
and settles Rowan.

---

## 4. Edge Cases

| Case | Behaviour |
| --- | --- |
| Night starts below the threshold | Rowan starts in `stirring`. No transition animation plays. |
| A repair crosses the threshold mid-night | Rowan returns to `asleep` on the next frame. No such repair exists today; the rule still holds. |
| A tent upgrade raises `maxHp` | The ratio is the only input, so the state updates without a special case. |
| Tent loss in cycle 1 | Rowan shows `roused` on the loss screen. The run ends. |
| Tent loss in cycle 2 or later | The rewind restores `tent.hp` from the checkpoint. Rowan returns to the checkpoint state on load. |
| Save at night, load at night | No sleep field is stored. The function recomputes the state. |
| `stirring` art is missing | The procedural fallback draws the `asleep` pose. No error and no crash. |
| Dusk | The sleep state is not applied. Rowan may still walk or work. The state starts at `begin_night()`. |
| Tent at exactly `0.5` | The comparison is `<=`, so Rowan stirs. A test covers this boundary. |

---

## 5. Dependencies

| Direction | System | What crosses the boundary |
| --- | --- | --- |
| Depends on | 15 Camp | The tent object and its `hp` / `maxHp`. Rowan **reads** them and never writes them. |
| Depends on | 8 Phase Loop | The phase name decides when the sleep state applies — `night` only. |
| Depends on | 4 Game Data | `_validate_rowan()` must skip `_`-prefixed keys in `rowan_orders.json`. |
| Depends on | 20 Sprite Library | `rowan_frames("stirring")` and the fallback. |
| Depended on by | 21 World Renderer | Draws Rowan through `anim_state()`. **The renderer needs no change.** |
| Depended on by | 23 HUD | None. This rework adds no HUD element. |
| Related | 7 Save | No new persisted field. The state is derived. |

**Bidirectional note.** System 15 has no GDD yet. When it is written, it must record
that 18 reads `tent.hp` and `tent.maxHp` and that it never mutates them.

**Owned state.** Sir Rowan owns `state`, `order`, `target`, `work_time` and
`work_ticks`. The sleep state is derived and owns nothing.

---

## 6. Tuning Knobs

| Knob | Location | Default | Safe range | Affects |
| --- | --- | --- | --- | --- |
| `_sleep.stir_ratio` | `data/rowan_orders.json` | `0.5` | `0.2`–`0.8` | When Rowan stirs |
| `stirring` frame count | art pipeline | 2–3 | 2–4 | Readability of the stir |
| Dawn repair | `game.gd:1087` | `22.0` | not a knob — existing value | Whether a night settles him |
| Fortify heal | `data/rowan_orders.json` | `15` | existing balance range | Whether dusk settles him |

`TENT_MAX_HP` is frozen. It belongs to system 1 World Layout.

---

## 7. Acceptance Criteria

1. **Unit test — state function.** `sleep_state()` returns `asleep` at `1.0`,
   `stirring` at `0.5`, `stirring` at `0.25`, and `roused` at `0.0`.
2. **Unit test — settle.** A ratio of `0.51` returns `asleep`. A ratio of `0.50`
   returns `stirring`.
3. **Behaviour test.** Apply tent damage that lowers `r` from `0.8` to `0.4`. Assert
   that `anim_state()` returns `stirring` on the next update.
4. **Behaviour test.** Apply the fortify heal after that damage. Assert that the state
   returns to `asleep` when `r > 0.5`.
5. **Regression.** The full suite passes. Today it runs 952 checks with 0 failures.
6. **Visual evidence.** Retain one screenshot in `production/qa/evidence/` that shows
   all three states at 960×540 in the night grade. The stirring pose must read as a
   silhouette.
7. **Save check.** Save during a night, change the tent ratio, load again. Assert that
   the state matches the restored ratio and that the save payload has no sleep field.
8. **No side effects.** The balance harness output is unchanged. No mark, tower or
   wave value changes.
