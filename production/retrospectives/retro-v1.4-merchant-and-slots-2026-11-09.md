# Retrospective: v1.4 — Merchant and Free Slots (milestone close)

**Period**: 2026-11-09 (one working session, run autonomously under a standing
instruction to take recommended decisions without interruption)
**Generated**: 2026-11-09
**Record used**: option C at `workflow: minimal` — the nine stories in
`production/epics/merchant-and-slots/`, since the project has no sprint plans.

## Metrics

| Metric | Planned | Actual | Delta |
|---|---|---|---|
| Stories | 9 | 9 Done | 0 |
| Completion Rate | — | 100% | — |
| Acceptance criteria | 58 across nine stories | all ticked | 0 |
| Automated checks | — | 840 passing, 0 failing (up from 649) | +191 |
| Bugs found | — | 6 (see below) | — |
| Bugs fixed | — | 6 | — |
| Unplanned tasks | — | 2 (harness pad resolution, harness node retention) | +2 |
| Commits | — | 0 (work is uncommitted by instruction) | — |
| Changed paths | — | 34 modified, 48 new | — |

## Velocity Trend

| Sprint | Planned | Completed | Rate |
|---|---|---|---|
| v1.3 (previous) | 8 | 8 | 100% |
| v1.4 (current) | 9 | 9 | 100% |

**Trend**: stable at 100%. Both milestones ran as one autonomous session with a
risk-first build order; the count is a planning honesty signal, not a velocity
measure — no story was dropped or split.

## What Went Well

- **The riskiest item went first and stayed fixed.** Save v5 with pad
  coordinates, the migration chain bug (`_migrate_v3` stamping `VERSION`, which
  would have skipped v4→v5), and the checkpoint pad semantics were all handled
  before any of the seven player-facing features. Nothing downstream had to
  reopen them.
- **Test count grew with the feature, not after it.** 834 checks were already
  green before story 009; the sweep story added the merchant-cap and zero-pad
  harness checks (840 total) rather than closing on a paper sweep.
- **The balance harness was made honest before it was trusted.** Two v1.4
  hazards — a stale pad anchor measuring ground the player cannot build on, and
  a zero-pad run reporting a clean sweep — were both turned into loud failures.
  The final sweep places 7.0 pads per run and says so.
- **Every UI story has retained, looked-at evidence** (placement rings, merchant
  screens, mark purchase, trade, chained gather, wood drop, wave banner), each
  with a content-hash stamp beside it.
- **A v1.3 action item was closed with a cause, not a shrug.** The exit-time
  ObjectDB warning is now explained: each harness `Game` instance is retained,
  so the count scales with the number of runs (6 → ~196). It remains an
  advisory, now with a diagnosed cause in the smoke report.

## What Went Poorly

- **Stories 005–008 ran sequentially, not in parallel.** All four edited
  `scripts/core/game.gd`, so the file-overlap batching that was agreed for the
  milestone necessarily serialised them. The batch plan said "005–008 together";
  the actual constraint was "005–008 one at a time". This is a deviation from
  the agreed sequencing and is reported as one.
- **The report's first draft conflated marks with stacks.** `data/fang_marks.json`
  caps each mark at 1–3 stacks; the harness counts purchases, so "14 marks by
  night 14" was wrong on its face (there are only 12 marks). Caught by reading
  the data file against the prose — a reminder that a number in a table is a
  claim that needs a source.
- **The sweep's party gate produced a FAIL verdict that is not a defect.** The
  registered 15-point bound is a per-mark bound; applying it to a party holding
  fourteen stacks made the verdict say FAIL while every mark passed. The fix was
  to split the gates and keep the numbers visible — but the harness shipped that
  contradiction until it was read.
- **Two self-inflicted breakages again needed a full suite run to find** (a
  merged-line edit, and a `game.free()` on a `RefCounted` that produced 25
  failures). Same class as v1.3; parse checks caught the first, not the second.

## v1.3 action items — status

1. **ObjectDB leak at exit** — *diagnosed, not fixed.* Each `run_one` builds a
   fresh `Game` tree and it is retained rather than collected; the count scales
   with harness runs. Advisory; follow-up for a harness teardown.
2. **Tower-composition comparison in the harness** — *not done.* Still needed
   before any tower retune; the v1.4 report changes no tower values.
3. **Cycle-2 Widow playtest** — *partly answered by data.* The harness now
   clears it 64% (was 0%) and reaches cycle 3 for the first time; cycle 3 is the
   new wall at 62.5% / 30% / 0%. A human playtest is still the only way to judge
   whether that wall is fair.
4. **CI decision** — *still open.* No CI exists; the suite runs on the project
   runner.
5. **Commit the v1.3 changeset on instruction** — *still pending.* v1.4's
   changeset now sits on top of it.

## New action items

1. **Decide the party gate.** The per-mark gate passes; the party gate fails by
   construction. Either report the party arm as a reading or register a party
   bound in the brief before v1.5's sweep.
2. **Playtest cycle 3**, and the merchant price table, which no seed ever
   declined (the daily cap binds first).
3. **Give the harness a teardown** so the suite exits without the ObjectDB
   warning, or accept and document the advisory permanently.
4. **Stage parallelisable stories by file, not by theme** — the 005–008 batch
   shared one file and had to serialise; the story metadata should carry its
   touched files so the batch is decidable before work starts.

## Lessons carried into v1.5

- A bound registered for one mark does not transfer to a party; say which unit
  the bound is in when it is registered.
- A harness that can silently measure nothing is worse than a failing one — make
  the null case loud.
- If a table cell is a derived count, name the thing counted (marks vs stacks).
