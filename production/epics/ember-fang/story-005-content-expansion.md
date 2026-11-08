# Story 005: Content expansion

> **Epic**: Ember & Fang — v1.1
> **Status**: Complete
> **Layer**: Feature
> **Type**: Config/Data
> **Estimate**: M
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: [set by /dev-story when implementation begins]

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 5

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

- [ ] Two new enemy types and one new tower are added through data files, with no new content branches in core code.
- [ ] The new enemies occupy distinct roles: one attacks at range, one changes the board on death.
- [ ] The new tower offers a support role rather than a fourth damage variant.
- [ ] New enemies appear in wave generation and the new tower appears in the build menu.
- [ ] Malformed entries fail at load with a clear message.
- [ ] The balance harness runs with the new content and reports no unwinnable or trivial night.
- [ ] A smoke check passes.

---

## Implementation Notes

- Data only: every new behaviour the two enemies need must already exist as a flag in the schema, or be added as a generic capability in Story 002's loader.
- If a new capability is unavoidable, add it behind a data flag, not an `if type ==` branch.
- Balance the additions against the Story 001 report.

---

## Out of Scope

- Story 002: the data loader itself.
- Story 006: playtest.

---

## Files

- `data/enemies.json`
- `data/towers.json`
- `data/waves.json`
- `scripts/core/enemy.gd`
- `scripts/core/enemies.gd`
- `scripts/core/towers.gd`
- `scripts/core/game.gd`
- `tests/unit/content_schema_test.gd`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Config/Data
**Required evidence**:
- smoke check pass in `production/qa/smoke-*.md`

**Status**: [x] Created and passing

---

## Dependencies

- Depends on: `production/epics/ember-fang/story-004-campaign-arc.md`
- Unlocks: `production/epics/ember-fang/story-006-playtest.md`
