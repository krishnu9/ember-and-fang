# Story 004 evidence — Campaign arc

- `foreshadow-night3.png` — night 3 shows its name ("THE TREELINE STIRS") in
  the dusk banner and the HUD, with Widow eyes at the treeline.
- `dawn-rowan.png` — dawn after a night with a Rowan order.
- `epilogue.png` — surviving night 5: "SIR ROWAN WAKES. THE CAMP HELD."

Verified:
- Five named nights, each with its own darkness value from `data/nights.json`.
- Foreshadowing on nights 2–4; the Widow still appears only on night 5.
- The dawn epilogue wakes Sir Rowan and reaches the win state.
- No new gameplay rules: the arc is names, light and presentation.

Automated: `tests/unit/campaign_arc_test.gd` (11 checks).
