# Story 002: Mark state, dawn draft flow and save v4

> **Epic**: Ember & Fang — v1.3 Fang Marks
> **Status**: Done
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (minimal tier)
> **Last Updated**: 2026-11-09

## Context

**GDD**: `design/game-brief.md` — "MVP — v1.3 scope", items 3 and 5
**Requirement**: TR-FANG-002 (no TR registry at the minimal tier)

**ADR Governing Implementation**: N/A — minimal tier.
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7 | **Risk**: MEDIUM
**Engine Notes**: `SaveGame.VERSION` gates every future schema. Migration must dispatch by source version; the old `_migrate_legacy` is not version-aware and would destroy a v3 save if called on it.

---

## Acceptance Criteria

- [ ] `Game` owns `marks`, `draft_pending`, `draft_offers`, `draft_rerolled`, `drafted_days` and `widow_claimed_cycle`; `setup_title` and `start_run` reset them.
- [ ] Clearing a night opens a draft at dawn for that night unless that day was already drafted in this cycle; the dawn countdown does not tick while `draft_pending`.
- [ ] `resolve_draft(i)` applies the chosen mark, clears the pending state, records the day, writes the mark state into the cycle checkpoint and saves; `reroll_draft()` re-offers once per cycle.
- [ ] Save schema v4 stores and restores all mark state; a v3 save migrates to v4 keeping cycle, checkpoint, slots, Rowan and towers, with empty marks; v1/v2 still migrate.
- [ ] A static v3 fixture proves the migration; the existing v3 round-trip test still passes.
- [ ] An unknown future version is still refused rather than loaded.

---

## Implementation Notes

- `drafted_days` is deliberately **not** restored by `restore_checkpoint`: a replayed cycle must not draft again, while marks already earned are kept.
- Version dispatch: `version <= 2` → `_migrate_legacy`, then `version == 3` → `_migrate_v3`. `_migrate_legacy` stamps 3, `_migrate_v3` stamps 4.
- `restore_run` must resume into the draft state when the save has `draft_pending`, not always into a day.
- JSON numbers restore as floats: normalise arrays of ints and mark stacks.

---

## Out of Scope

- Story 003: the harness calling the draft.
- Story 006: drawing the cards.

---

## Files

- `scripts/core/game.gd`
- `scripts/autoload/save_game.gd`
- `tests/unit/save_v4_migration_test.gd`
- `tests/test_runner.gd`

---

## QA Test Cases

N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `tests/unit/save_v4_migration_test.gd` run headlessly, plus the existing suite staying green.
**Status**: [x] Created — mark state, save v4 and the draft flow shipped in 93ef362. The draft half was superseded by v1.4 (forced draft removed, save v5, merchant); `tests/unit/save_v5_migration_test.gd` now carries the v1–v4→v5 chain, and `game.gd` still owns `marks` and `widow_claimed_cycle`.

---

## Dependencies

- Depends on: `story-001-mark-roster-and-draft-module.md`
- Unlocks: `story-006`, `story-007`, `story-008`
