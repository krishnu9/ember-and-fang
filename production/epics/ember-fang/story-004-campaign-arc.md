# Story 004: Campaign arc

> **Epic**: Ember & Fang — v1.1
> **Status**: Complete
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: L
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: [set by /dev-story when implementation begins]

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 4

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7 | **Risk**: NOT ASSESSED (no VERSION.md risk rating)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**:
- Required: N/A (minimal — no control manifest)
- Forbidden: N/A (minimal — no control manifest)
- Guardrail: N/A (minimal — no control manifest)

---

## Acceptance Criteria

- [ ] Each night 1–5 has a name, shown in the dusk banner and the night HUD.
- [ ] Each night applies a distinct sky, palette and light state at dusk, reverted at dawn.
- [ ] The Widow is foreshadowed on nights 2–4 through escalating environmental cues before her night-5 appearance.
- [ ] Sir Rowan's day order from that day is reflected in the dawn camp state.
- [ ] Surviving night 5 plays a dawn epilogue in which Sir Rowan wakes.
- [ ] The arc adds no new gameplay rules; night definitions live in the data files.
- [ ] Screenshots of the foreshadowing and the epilogue are retained in `production/qa/evidence/`.

---

## Implementation Notes

- Night names and visual presets go in `data/nights.json`; do not branch on day numbers in `game.gd`.
- Reuse `LightMap` and the existing palette rather than adding new rendering paths.
- The epilogue is a presentation state, not a new game phase unless unavoidable.

---

## Out of Scope

- Story 005: new enemies and towers.
- Story 006: playtest.

---

## Files

- `data/nights.json`
- `scripts/core/game_data.gd`
- `scripts/core/game.gd`
- `scripts/ui/fx_view.gd`
- `scripts/autoload/debug.gd`
- `tests/unit/campaign_arc_test.gd`
- `production/qa/evidence/campaign-arc-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- retained screenshots in `production/qa/evidence/` plus sign-off in `production/qa/evidence/campaign-arc-evidence.md`

**Status**: [x] Created and passing

---

## Dependencies

- Depends on: `production/epics/ember-fang/story-003-sir-rowan-day-foreman.md`
- Unlocks: `production/epics/ember-fang/story-005-content-expansion.md`
