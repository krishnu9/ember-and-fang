# Story 006: Playtest

> **Epic**: Ember & Fang — v1.1
> **Status**: Blocked — BLOCKED: automated verification is green and all artifacts exist; awaiting five human testers. No export templates installed, so testers run `./run.sh`.
> **Layer**: Presentation
> **Type**: Integration
> **Estimate**: S
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: [set by /dev-story when implementation begins]

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 6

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

- [ ] A local export build is produced from the v1.1 source and runs on a machine other than the development one.
- [ ] A one-page session guide is written: controls, goal, expected session length.
- [ ] Five external testers each complete at least one run.
- [ ] The report records where each tester quit, what confused them, their difficulty read per night, and whether they understood the day orders.
- [ ] Findings are prioritized and recorded in `production/qa/playtest-v1.1.md`.
- [ ] No gameplay code changes are made in this story.

---

## Implementation Notes

- This story produces evidence, not features.
- Ask testers to narrate confusion rather than rate the game.
- Feed findings into the next milestone decision, not directly into code.

---

## Out of Scope

- Any code change beyond export configuration.
- Meta-progression, which is not in v1.1.

---

## Files

- `production/qa/feature-verification-v1.1.md`
- `production/qa/playtest-session-guide.md`
- `production/qa/playtest-v1.1.md`
- `production/qa/evidence/` (screenshots)
- `tests/integration/playthrough_test.gd`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- playtest document `production/qa/playtest-v1.1.md`

**Status**: [ ] Artifacts ready; execution pending

---

## Dependencies

- Depends on: `production/epics/ember-fang/story-005-content-expansion.md`
- Unlocks: None
