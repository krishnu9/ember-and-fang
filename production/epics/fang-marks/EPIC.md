# Epic: Ember & Fang — v1.3 Fang Marks

> **Layer**: Core → Feature → Presentation
> **Status**: Done
> **GDD**: `design/game-brief.md`
> **Milestone**: v1.3

## Goal

Give Sir Pip a build of his own: after every cleared night the player drafts one
of three Fang Marks, so two runs with the same towers play differently because
the dog fights differently, not because he hits harder.

## Scope

The seven v1.3 MVP items in `design/game-brief.md`. No meta-progression, no bark
marks, no rarity, no crafting or respec.

## Build order

1. Mark roster, data file, validator and a pure draft module
2. Persistence spine and save v4
3. Harness integration and hook primitives
4. Bite family effects
5. Dash and survival families
6. Draft UI, HUD tray and retained screenshots
7. Widow signatures and `widow_claimed_cycle`
8. Full balance sweep, regression and `production/qa/balance-v1.3.md`

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | Fang Mark roster, data file and pure draft module | Logic | Done | N/A (minimal) |
| 002 | Mark state, draft flow and save v4 | Integration | Done | N/A (minimal) |
| 003 | Harness integration and hook primitives | Integration | Done | N/A (minimal) |
| 004 | Bite family effects | Logic | Done | N/A (minimal) |
| 005 | Dash and survival family effects | Logic | Done | N/A (minimal) |
| 006 | Draft cards, HUD tray and retained screenshots | UI | Done | N/A (minimal) |
| 007 | Widow signatures and cycle lifetime | Logic | Done | N/A (minimal) |
| 008 | Balance sweep, regression and v1.3 report | Config/Data | Done | N/A (minimal) |
