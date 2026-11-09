# Smoke Check Report
**Date**: 2026-11-09
**Sprint**: v1.4 — Merchant and Free Slots (EPIC `production/epics/merchant-and-slots/`)
**Engine**: Godot 4.7 (GL Compatibility), code root `scripts/`
**QA Plan**: Not found — smoke-check is optional at `qa.level: minimal`; the
harness-equivalent for this milestone is `production/qa/manual-test-plan-v1.4.md`
**Argument**: sprint (no platform flag)

> Written autonomously under the standing instruction for this session
> ("take all recommended decisions without my interference"), so the usual
> "may I write this?" prompt was not raised. The content is otherwise the
> report the skill would have written after approval.

---

### Automated Tests

**Status**: PASS (840 checks, 840 passing; the runner emitted exit-time object
warnings — see Warnings)

The project does not vendor gdUnit4, so the literal Godot CI command
(`… GdUnitCmdTool.gd …`) would have reported NOT ASSESSED. The project's own
runner was used instead:

```bash
./run.sh --headless res://tests/test_runner.tscn
```

Result: **840 checks, 0 failures** across 22 unit test files and 2 integration
files, including the balance harness self-check (pads, merchant cap, marker
line) and the full playthrough test. Up from 649 at v1.3.

---

### Test Coverage

| Story | Type | Test File | Coverage Status |
|-------|------|-----------|----------------|
| 001 — Save v5 and dynamic pads | Integration | `tests/unit/save_v5_migration_test.gd`, `tests/unit/save_v3_migration_test.gd`, `tests/integration/content_save_test.gd` | COVERED |
| 002 — Buildable ground and placement | UI | `tests/unit/placement_test.gd`, screenshots in `evidence/story-002-buildable-ground-and-placement/` | COVERED |
| 003 — Merchant replaces the draft | UI | `tests/unit/merchant_flow_test.gd`, screenshots in `evidence/story-003-merchant-replaces-draft/` | COVERED |
| 004 — Widow signature free | Logic | `tests/unit/widow_marks_test.gd` (free grant, once per cycle, carry-over, checkpoint rewind) | COVERED |
| 005 — Rowan node targeting | Logic | `tests/unit/rowan_orders_test.gd`, screenshot in `evidence/story-005-rowan-node-targeting/` | COVERED |
| 006 — Hold to gather | UI | `tests/unit/hold_gather_test.gd`, screenshot in `evidence/story-006-hold-to-gather/` | COVERED |
| 007 — Battle drops | UI | `tests/unit/battle_drops_test.gd`, screenshots in `evidence/story-007-battle-drops/` | COVERED |
| 008 — Wave flavour | UI | `tests/unit/rowan_orders_test.gd` (scout text), screenshots in `evidence/story-008-wave-flavour/` | COVERED |
| 009 — Sweep and report | Config/Data | `tests/balance_sim_test.gd`, `production/qa/balance-v1.4.md` | COVERED |

**Summary**: 9 covered, 0 missing, 0 expected.

---

### Manual Smoke Checks

- **Launch**: `./run.sh` starts, the title screen renders, `--auto-start` begins
  day 1. Retained at `production/qa/evidence/v1.4-smoke-launch.png`.
- **Critical path**: placement → build → salvage, the merchant's three sections,
  a mark purchase and the daily lock, a trade, a hold-gather chain, a wood drop
  and a night repair, a wave banner with no counts — all exercised through the
  debug flags and captured in the per-story evidence folders above.
- **Performance**: not profiled this milestone (no `perf_budgets` set). The
  headless suite and 25-seed sweep complete without timeouts.

---

### Missing Test Evidence

None. Every Logic and Integration story has an automated test, and every UI
story has retained screenshots. `production/qa/manual-test-plan-v1.4.md` lists
the 27 hands-on cases a human should still run.

---

### Warnings

1. **Exit-time object reports, now diagnosed.** A plain headless launch reports
   `4 ObjectDB instances were leaked at exit` (v1.3 reported 6 — same class).
   The suite reports **227**. The difference is the balance harness: each
   `run_one` builds a fresh `Game` tree that is retained rather than collected,
   so the count scales with the number of harness runs (~28 objects × 8 runs),
   not with anything a player does. `Game` is `RefCounted`; this is a retention
   chain, not a leak per launch. Advisory; a harness teardown is a v1.5
   follow-up. Also `5 RID allocations of type '…DummyTextureStorage…'` at exit,
   the headless dummy renderer's own report.
2. **gdUnit4 is not installed** — the documented Godot CI command cannot run as
   written. The custom runner covers it, but there is still no CI
   (`.github/workflows` absent) and no decision on which command it would run.

---

### Verdict: PASS WITH WARNINGS

- Automated suite ran and passed: 840 checks, 0 failures.
- No story has MISSING test evidence.
- Launch and critical-path checks pass; every UI story has a retained screenshot.
- Warnings: the diagnosed harness-retention report, and the runner-vs-gdUnit4 /
  no-CI decision.

At `qa.level: minimal` this gate is advisory — it never blocks hand-off. The
two warnings are advisory follow-ups, not blockers.

**QA hand-off**: no `qa-plan` exists; sharing `production/qa/balance-v1.4.md`,
`production/qa/manual-test-plan-v1.4.md` and `production/qa/evidence/` with the
qa-tester agent is the practical equivalent for this milestone.
