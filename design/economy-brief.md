---
status: reverse-documented
source: scripts/core
date: 2026-11-08
commit: d8fb3a7
---

# Economy Brief

> **Reverse-documented from implementation** — generated from `scripts/core` at
> commit `d8fb3a7`. Records observed behaviour; intent confirmed by the author on
> 2026-11-08. Where this document and the code disagree, do not assume the
> document is the requirement.

## Starting state

| Resource | Start | Gathered per morning (all nodes regrown) |
|---|---|---|
| Wood | 8 | 24 (6 nodes × 4 charges × 1) |
| Stone | 4 | 15 (5 nodes × 3 charges × 1) |
| Berries | 3 | 20 (5 nodes × 2 charges × 2) |
| Herbs | 2 | 8 (4 nodes × 2 charges × 1) |

Gathering takes 1.0s for wood and 0.8s for everything else, per charge.

## Income

- **Night clear:** `8 + 2×night` wood, `6 + night` stone, +2 berries, +2 herbs.
- **Drops:** 16% chance per kill of a berry or herb (25% herb); carapace also
  drops stone 50% of the time.
- **Boss:** +6 wood, +6 stone, +2 herbs, plus seven berry/herb pickups.

## Sinks

| Purchase | Cost |
|---|---|
| Arrow tower | 12 wood, 4 stone |
| Bramble patch | 8 wood, 2 herbs |
| Ember brazier | 6 wood, 10 stone, 1 herb |
| Arrow upgrades | 14W+8S, then 22W+16S |
| Bramble upgrades | 10W+2H, then 16W+3H |
| Brazier upgrades | 12S+2H, then 20S+3H+8W |
| Tower repair (45 HP) | 4 wood, 2 stone |
| Tent patch (50 HP) | 5 wood, 1 herb |
| Reinforce tent (+40 max HP) | 14W+6S, then 22W+10S |
| Sharpen blade (+4 bite) | 10S+4W, then 18S+8W |
| Reinforce armor (+18 max HP) | 8S+2H, then 16S+2H |
| Stoke campfire (+12% tower damage) | 10W+4S, then 16W+8S |

Salvage refunds `floor(spent × 0.5)` per resource.

## Intent (confirmed)

- Berries are the tension currency: healing competes directly with bramble cost
  and camp upgrades.
- Stone gates armor and the brazier; wood is the universal currency.
- Herbs gate towers and camp progression, keeping gathering relevant late.

## Follow-up

- The morning berry supply (20) roughly matches one heal per berry (20 HP).
  Confirm that is meant to out-pace night damage, or flag it in `@balance-check`.
