# Playtest report — v1.1

**Status**: CLOSED 2026-11-09 by owner decision — one author playthrough of the post-v1.4 build; the five-external-tester criterion was waived. That session's feedback was about UI, mechanics feel, difficulty and art, with no new content wanted; the items feed the v1.5 refinement scope in `design/game-brief.md`.

Method: give each tester `playtest-session-guide.md` and let them play one run
without narration. Record what they did, not what they liked.

## Participants

| # | Tester | Reached night | Quit reason | Session length |
|---|---|---|---|---|
| 1 | Author (first run, leaked save) | 5 | Completed the run | ~25 min |
| 2 | Automated (agent-desktop) | 1 | Camp fell on night 1 | ~4 min |
| 2 | | | | |
| 3 | | | | |
| 4 | | | | |
| 5 | | | | |

## Per-night read

| Night | Testers who reached it | Died | Notes |
|---|---|---|---|
| 1 | | | |
| 2 | | | |
| 3 | | | |
| 4 | | | |
| 5 | | | |

## Questions to answer from the notes

1. Did testers understand the day orders without being told? Which order was
   never chosen?
2. Was the berry trade-off legible — did anyone say they had to choose between
   healing and building?
3. Where was the first confusion? (Watch, do not ask leading questions.)
4. Was night 5 a fair finale or a wall? How many reached it, and how many
   survived it?
5. Did anyone use salvage or repair? If not, why?

## Live automation session (agent-desktop + CGEvent helper)

- Permissions: accessibility and screen recording granted.
- `agent-desktop` drove observation (`list-windows`, `screenshot`) and mouse
  clicks. Held keys (`key-down`/`key-up`) are unavailable in stateless mode, so
  a small Swift `CGEvent` helper delivered key holds.
- Verified live: clean start at 8/4/3/2, movement, the Rowan four-order panel,
  Fortify selection, the camp-upgrades panel, the four-defense build menu, a
  Bramble built on the north pad, night 1 starting, and the compact HUD.
- The automated player lost night 1 twice (2 kills, 1 defense). It cannot aim
  or reposition like a human, so this is **not** a balance verdict.

## Findings (priority order)

1. **Unlimited materials made the run trivial.** Not a design issue: a test run
   had left `emberfang_run.json` with 9999 of every resource and the game
   resumed it. Fixed — tests now suspend autosave, and the leaked save was
   deleted.
2. **The Widow's foreshadowing was invisible.** The 1px particles could not be
   seen at 480×270. Fixed — a held pair of eyes with a glow, a fade, and a
   one-time toast ("SOMETHING WATCHES FROM THE TREES").
3. **The HUD was too large for fullscreen and hid the north approach.** Fixed —
   phase/time moved into a compact left block; the top centre is now clear.
4. **The Lantern had no sprite** and crashed the draw loop when built. Fixed —
   procedural post-and-lamp visual plus a fallback for any data-only tower.
5. **The dog could get permanently stuck.** Knockback moved him without collision
   checks; pushed inside a tree, every movement step still overlapped and was
   reverted. Fixed — `Util.depenetrate` pushes an overlapping entity out, and
   knockback now uses the collision-aware move.
6. **Two bottom resource nodes were hidden behind the ability bar** (wood at
   112,240 and herbs at 58,238). Moved up to y=214. Background trees are
   decoration and are not gatherable; only nodes with a prompt are.
7. **Fallen defenses vanished.** They now break in place and are repaired for
   half of what was spent, via a BROKEN pad menu. Enemies ignore broken towers.
8. **With real resources, night 1 is not trivial.** The "too easy" first run was
   the leaked save. The clean economy is materially harder; a human playtest is
   required before any difficulty change.

## Decision

Re-run with the clean save before judging difficulty; the first run cannot be
used for balance because it had unlimited materials.

- [ ] Night 5 needs no change.
- [ ] Night 5 needs tuning: ______.
- [ ] A day order needs replacing or clarifying: ______.
- [ ] Content added in v1.1 needs rebalancing: ______.
