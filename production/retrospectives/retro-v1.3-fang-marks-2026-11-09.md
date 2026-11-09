# Retrospective: v1.3 — Fang Marks (milestone/epic close)

**Period**: 2026-11-08 -- 2026-11-09 (one working session, run autonomously under
a standing instruction to take recommended decisions without interruption)
**Generated**: 2026-11-09
**Record used**: option C at `workflow: minimal` — the eight closed stories in
`production/epics/fang-marks/`, since the project has no sprint plans.

## Metrics

| Metric | Planned | Actual | Delta |
|---|---|---|---|
| Stories | 8 | 8 Done | 0 |
| Completion Rate | — | 100% | — |
| Acceptance criteria checked | 6 × 2 (stories 007, 008) + earlier stories | all | 0 |
| Automated checks | — | 649 passing, 0 failing | — |
| Bugs found | — | 3 (burn floor, parse error, boss-time instrumentation) | — |
| Bugs fixed | — | 3 | — |
| Unplanned tasks | — | 2 (brazier retune, smoke-level performance reading) | +2 |
| Commits | — | 0 (work is uncommitted by instruction) | — |
| Changed paths | — | 14 modified, 27 new | — |

## Velocity Trend

| Sprint | Planned | Completed | Rate |
|---|---|---|---|
| v1.3 (current) | 8 | 8 | 100% |

**Trend**: `NOT ASSESSED — NO DATA` — no earlier sprint or retrospective exists
to compare against.

## What Went Well

- **All eight stories closed with evidence.** Every Logic/Integration story has a
  passing test file; the one UI story has retained screenshots; the balance story
  has a measured sweep and a written report. The 649-check suite is green.
- **The balance sweep produced a real result, not a formality.** 25 seeds × 3
  cycles for control/enabled plus 10 seeds × 1 cycle for each of the 12 mark
  ablations. Every mark sits inside both pre-registered bounds (max survival
  delta +0.0 points, worst Widow shift −6.1%), so "does a mark trivialise a
  night" is answered with numbers.
- **A silent cross-cutting bug was caught by the harness, not the player.** The
  one-point-per-call damage floor made burn frame-rate-dependent (20 dps at the
  harness step, 60 dps at 60 fps). Fixing it exposed a difficulty regression
  immediately (cycle-1 night 5 fell from 100% to 20.8%), and the data-only
  retune restored v1.2 parity.
- **The Widow signature tests cover lifetime, not just effect** — carry-over,
  forced offer, kill claim, checkpoint rewind, all-owned fallback — which is
  where the trickiest state lived.

## What Went Poorly

- **Two self-inflicted breakages cost a suite run each.** A two-argument
  `FangMarks.has(...)` call did not exist, and the parse error surfaced as 46
  cascading failures rather than one. A bad edit also merged two functions onto
  one line. Both were found only by running the full suite, which argues for
  running it after each structural edit, not at the end.
- **Boss kill times were silently unmeasured for several arms at first.** The
  claim flag was read after the policy acted, and the policy's own bite could
  kill the boss — so the Widow thresholds reported "n/a" for arms that had in
  fact killed her. Caught by inspecting the samples rather than trusting a PASS.
- **The ablation arms are not RNG-paired with their control.** A mark that
  spawns particles advances the global RNG, so arm and control stop sharing a
  seed path after the first draft. The aggregate bound still holds, but the
  per-night comparison is noisier than it should be.

## Blockers Encountered

| Blocker | Duration | Resolution | Prevention |
|---|---|---|---|
| Difficulty regression after the DoT fix (night 5: 100% → 20.8%) | ~1 hour of investigation | Proved against a HEAD worktree that v1.2 cleared 10 nights, then traced the loss to the burn floor being removed | A balance-sim run is now the first check after any damage-path change |
| Boss time unmeasured for some ablation arms | ~30 min | Moved the claim capture to the top of the tick loop | Instrumentation changes get their own sanity check (`boss_samples` per arm) |

## Estimation Accuracy

`NOT ASSESSED — NO DATA` — stories at `workflow: minimal` carry no estimates.

## Carryover Analysis

None. All eight stories are `Done`; nothing was carried.

## Technical Debt Status

- TODO: 0 · FIXME: 0 · HACK: 0 in `scripts/` and `tests/`
- Trend: `NOT ASSESSED — NO DATA` (no earlier count to compare)
- Known debt recorded rather than left as markers: the unpaired ablation RNG,
  the ObjectDB leak at exit (6 instances), and no CI workflow (the documented
  gdUnit4 command cannot run because gdUnit4 is not vendored).

## Previous Action Items Follow-Up

`NOT ASSESSED — NO DATA` — this is the first retrospective in the project.

## Action Items for Next Iteration

| # | Action | Owner | Priority | Deadline |
|---|---|---|---|---|
| 1 | Chase the 6 leaked ObjectDB instances: launch with `--verbose`, identify the orphan nodes, fix them | engine-programmer / godot-gdscript-specialist | High | before v1.4 starts |
| 2 | Arm the tower comparison in the harness — one Arrow-heavy and one Brazier-heavy policy on the same seeds — before retuning either (`balance-check` P1) | gameplay-programmer | Med | with the next balance pass |
| 3 | Playtest the cycle-2 Widow. The harness cannot clear night 10 on any of 25 seeds; decide from play whether `hp_per_cycle` 1.6 is too steep a step | producer + user | High | before retuning `hp_per_cycle` |
| 4 | Decide on CI: vendor gdUnit4 and use the documented command, or adopt the custom runner in a workflow | devops-engineer | Med | before the next milestone |
| 5 | Commit the v1.3 changeset — 41 paths are uncommitted and the branch is still `v1.2-cycles` | user | Med | on instruction |

## Process Improvements

- Run the full suite after every structural edit, not only at the end. The two
  breakages were cheap to fix and expensive to find late.
- Any instrumentation that feeds a threshold gets a "did it actually sample?"
  check alongside the threshold itself. A PASS with zero samples is not a PASS.
- Pair ablation arms to their control by cloning the RNG state at draft time,
  so per-mark deltas measure the mark rather than a diverged seed path.

## Summary

A clean milestone: eight of eight stories closed, 649 checks green, and the
balance question answered with a measured sweep instead of an opinion. The
single most important thing to change is to make the harness's comparative
claims cheaper to trust — paired RNG and an armed tower-comparison policy — so
the next balance pass is evidence rather than arithmetic.
