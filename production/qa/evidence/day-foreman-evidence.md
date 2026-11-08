# Story 003 evidence — Sir Rowan, Day Foreman

- `rowan-day.png` — Rowan standing in the camp during the day, before an order.
- `rowan-menu.png` — the four-order panel (Gather / Fortify / Scout / Rest),
  opened with `--open-menu=rowan`.

Verified:
- Four orders, one per day; the panel is read-only after a choice.
- Gather adds wood/stone at dusk; Fortify repairs the tent; Scout writes the
  next night's first wave into the HUD; Rest raises Sir Pip's effective max HP.
- Repeating the same order declines (1.0 / 0.6 / 0.3 / 0).
- Rowan walks to the job and sleeps at night.

Automated: `tests/unit/rowan_orders_test.gd` (14 checks).
