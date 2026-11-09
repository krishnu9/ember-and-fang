# Balance Check: Economy — Merchant, drops and repair (v1.4)

**Date**: 2026-11-09
**Domain**: Economy (resource faucets and sinks after removing the dawn draft)
**Inputs used**: `data/merchant.json`, `data/enemies.json`, `data/towers.json`,
`data/difficulty.json`, `data/waves.json`, `data/rowan_orders.json`,
`design/game-brief.md`, `production/qa/balance-v1.4.md`
**Inputs absent**: `design/registry/entities.yaml` (absent — empty stub until
`/design-system` runs), `design/gdd/` (absent by design at `workflow: minimal`;
`design/game-brief.md` is the design record, so no per-value target ranges exist
for prices or trade rates).
**Data path note**: values live in `data/` at the repo root, not the skill's
default `assets/data/`.

## Health Summary: CONCERNS

No degenerate strategy and no infinite resource loop: every trade pair converts
at a loss, the mark price table is paid only in berries and herbs, and the daily
purchase cap holds. The concern is that **the prices are not exercised** — the
one-purchase-per-day cap binds before price ever does, so the sweep validates
the cap and the drop rates but *not* the price table. The repair economy is
healthy on the measured numbers.

## Data Sources Analyzed

| Input | Status |
|---|---|
| `data/merchant.json` | FOUND — 3 offers/day, 1 purchase/day, 9 priced marks, 4 trades |
| `data/enemies.json` | FOUND — drop groups on 6 enemy types; Widow `bounty_resources` |
| `data/towers.json` | FOUND — 4 towers × 3 levels, costs read by repair |
| `data/difficulty.json` | FOUND — HP/damage/cycle curves |
| `data/waves.json` | FOUND — wave composition and flavour lines |
| `data/rowan_orders.json` | FOUND — gather order's `node_types` |
| `design/game-brief.md` | FOUND — states the v1.4 drop rates and the one-purchase rule |
| `production/qa/balance-v1.4.md` | FOUND — 25 seeds × 3 cycles, economy readings |
| `design/registry/entities.yaml` | ABSENT — no registry constants to judge against |
| `design/gdd/` | ABSENT — not required at `workflow: minimal` |

## Outliers Detected

| Item/Value | Expected Range | Actual | Issue |
|---|---|---|---|
| Normal enemy berry/herb drop | 16% (brief) | 0.16 on crawler, runner, spitter, splitter, armored | none — PASS |
| Normal enemy wood drop | 12% (brief) | 0.12 on the same five types | none — PASS |
| Carapace stone drop | 50% (brief) | 0.50 on armored | none — PASS |
| Widow direct bounty | "pays a direct bounty" (brief) | `{stone: 6, wood: 6, herbs: 2}` + 7 berry/herb + 2 wood pickups | none — PASS |
| Mark payment currency | berries/herbs only (brief) | no wood or stone in any of the 9 price rows | none — PASS |
| Purchases per day | at most 1 (brief) | 1.0 — the policy buys every day it can, never twice | none — PASS |
| Drops survive dawn | must not (brief) | `life` 18–30 s and cleared at dawn | none — PASS |
| Patches per night | no stated range | 0.0–2.8 (rises with wave size) | no stated range — not judged |
| Mark price (2–4 berries, 1–3 herbs) | no stated range | never declined by the policy | no stated range — not judged |
| Trade rates (4 wood→2 berries, 3 stone→2 herbs, 2 herbs→5 wood, 3 berries→2 stone) | no stated range | see the loop check below | no stated range — not judged |

## Degenerate Strategies Found

**None.** Two checks were run:

1. **Trade loop is lossy in both directions.** Wood → berries → stone → herbs →
   wood returns 4 wood as 2.22 wood (−44%); the reverse cycle returns 2 herbs as
   1.11 herbs (−44%). There is no pair (or cycle) of trades that converts
   resources without a loss, so the repeatable trade table cannot be farmed.
2. **Marks cannot be bought with combat drops alone at a rate that beats the
   cap.** Whatever the drops, one purchase per day is all the merchant accepts;
   the cap is the binding constraint in every one of the 25 seeds on every day.

## Progression Analysis

Mark acquisition is linear by design — one stack per day — and the sweep shows
exactly that: 0 stacks on night 1 of cycle 1, 4 by the first Widow, 9 by the
second, 14 by the third cycle's last night. The purchasable roster is 9 marks
holding 18 stacks in total (unique marks cap at 1, stackable ones at 2–3), and
the three Widow signatures are granted by kills rather than bought, so an
engaged player exhausts everything the merchant sells in about two cycles.
**No stall and no spike**: the power curve follows the cap, not the prices.

## Recommendations

| Priority | Issue | Suggested Fix | Impact |
|---|---|---|---|
| 1 | The price table is unvalidated — the daily cap binds first | Playtest with the cap at 1 and prices raised until a seed declines a purchase, or add a harness policy that budgets a mark against a tower | Makes the price data meaningful, or shows it should be removed |
| 2 | Party gate fails at cycle-3 nights 13–14 (see `balance-v1.4.md`) | Report-only; decide whether the brief needs a party bound | Avoids a retune that would flatten the roster |
| 3 | Cycle 3 is the new wall (62.5% / 30% / 0% on nights 13–15) | Playtest before any `hp_per_cycle` change | Design input, not a number |
| 4 | Salvage is untested by the harness | Add a salvage step to the active policy | Covers the slot-return economy path |

## Values That Need Attention

- **Mark prices** (`data/merchant.json`, 2–4 berries / 1–3 herbs): no stated
  range and no measured effect. Flagged for playtest; **not changed**.
- **Wood drop 0.12** and **stone drop 0.5**: inside the brief and producing a
  usable repair rate (0–2.8 patches a night). **Kept.**
- **Trade rates**: deliberately lossy (−44% per loop) and unchanged. Any future
  rate change must re-run the loop check above before it ships.
