# Story 003: Sir Rowan, Day Foreman

> **Epic**: Ember & Fang — v1.1
> **Status**: Complete
> **Layer**: Feature
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: [set by /dev-story when implementation begins]

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 3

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

- [ ] During the day, pressing `E` beside Sir Rowan opens a panel with exactly four orders: Gather, Fortify, Scout, Rest.
- [ ] Choosing an order closes the panel, locks it for the day, and visibly moves Rowan to the job where he works until dusk.
- [ ] Gather adds a stated amount of wood and stone at dusk; Fortify restores a stated amount of tent HP; Scout reveals the next night's wave composition in the HUD; Rest grants a stated one-night buff to Sir Pip.
- [ ] Repeating the same order on consecutive days gives diminishing returns, with the curve stated and visible in the panel.
- [ ] An order cannot be changed once chosen; the panel reopens read-only.
- [ ] Sir Rowan is asleep and cannot be ordered at night.
- [ ] The panel is fully operable by keyboard and readable at 480×270.
- [ ] A screenshot of the panel and of Rowan working is retained.

---

## Implementation Notes

- Reuse the existing menu layout math and the `question`-free in-game menu pattern.
- Rowan is a day-only actor; do not add him to enemy targeting.
- The four effects are tuning values and belong in the data files from Story 002.
- Scout reads the same wave definition the `WaveRunner` will use, so the preview cannot lie.

---

## Out of Scope

- Story 004: the campaign arc that shows Rowan's routine changing.
- Story 005: new content.

---

## Files

- `scripts/core/rowan.gd`
- `data/rowan_orders.json`
- `scripts/core/game.gd`
- `scripts/core/dog.gd`
- `scripts/ui/world_view.gd`
- `scripts/ui/fx_view.gd`
- `tests/unit/rowan_orders_test.gd`
- `production/qa/evidence/day-foreman-evidence.md`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- retained screenshot of each screen touched, in `production/qa/evidence/`

**Status**: [x] Created and passing

---

## Dependencies

- Depends on: `production/epics/ember-fang/story-002-content-data-tables-and-save.md`
- Unlocks: `production/epics/ember-fang/story-004-campaign-arc.md`
