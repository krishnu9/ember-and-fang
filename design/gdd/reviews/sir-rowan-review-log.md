# Review Log: Sir Rowan — The Stake

## Review — 2026-11-25 — Verdict: NEEDS REVISION

Review mode: lean · Workflow: standard
Scope signal: S
Specialists: none (lean mode — no specialist delegation)
Blocking items: 4 | Recommended: 5
Summary: The concept and thresholds hold. The four blockers are implementability
defects: the data key breaks the order validator, the derived-versus-stored state
seam is unstated, `awake` collides with an existing state name, and the phase
scope starts at dusk instead of nightfall.
Prior verdict resolved: First review

Findings:
- [BLOCKING] Formulas: `sleep_threshold` in `rowan_orders.json` fails `_validate_rowan()` (`game_data.gd:203-206`), which requires `label` and `target` on every top-level key.
- [BLOCKING] Detailed Rules: "derived, not stored" contradicts `save_game.gd:101`, which persists `rowan.state`, and Rowan has no way to read the tent.
- [BLOCKING] Detailed Rules: `awake` collides with `rowan.gd:88` `wake()` and `anim_state()` already maps `"awake"` to `"idle"`.
- [BLOCKING] Detailed Rules: rule 1 applies the state at dusk, but Rowan still walks and works until `begin_night()` calls `rowan.sleep()` (`game.gd:1047`).
- [RECOMMENDED] Detailed Rules: `Rowan.HOME (214,152)` sits 42.05 px from the tent light hole centred at `(196,114)` with radius 42 (`light_view.gd:32`) — just outside the lit area.
- [RECOMMENDED] Acceptance Criteria: AC1 and AC2 test the same 0.5 boundary.
- [RECOMMENDED] Acceptance Criteria: AC5 cites "952 checks" from `systems-index.md` (2026-11-10); the suite was not run in this review.
- [RECOMMENDED] Dependencies: 15 Camp, 8 Phase Loop, 23 HUD and 7 Save have no GDD files.
- [RECOMMENDED] Overview: Player Fantasy is absent (advisory at `standard`).

Reviewed-Content-Hash: design/gdd/sir-rowan.md 52cea1454b4d320a73b21147328197dc3cfa5c50
Reviewed-Content-Hash: design/registry/entities.yaml 1a7a9546e8331734acef3fc224b6a672e1cb193b
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/game-concept.md 4d741479964ece0941d0252524d4c232906afa01
Reviewed-Content-Hash: design/gdd/systems-index.md 77ff2ace37aca1404f4d203212b9d10dbb93e0da
Reviewed-Content-Hash: scripts/core/game_data.gd b2a5735ad5da3595861f27d010ba92137fe086c0
Reviewed-Content-Hash: scripts/core/rowan.gd b4ff9d2971fbcf392b195d5723b73a7409b06ee0
Reviewed-Content-Hash: scripts/core/game.gd 6d7906834f973ab56cdb443675b867020ef938e6
Reviewed-Content-Hash: scripts/core/world_layout.gd 149a1b899ff1d44eba3a3a18206f3cf302936150
Reviewed-Content-Hash: scripts/autoload/save_game.gd 320b85916555a40ffcd5f2066fb7c0e57bfea793
Reviewed-Content-Hash: scripts/autoload/art_library.gd f85774b25dfbb18f476c20ceb27ff6addb29f5c7
Reviewed-Content-Hash: scripts/ui/light_view.gd 7ad627c58111ab6bd7b3532e1d7e842a8b8ba0f2
Reviewed-Content-Hash: tools/aseprite/rowan.lua e0a68b70ed4b43bd8baecc6f401218860aa728bb
Reviewed-Content-Hash: data/rowan_orders.json 4f72c440cc8596367e5fbe3c13e97b7c6d661f70

## Review — 2026-11-26 — Verdict: APPROVED

Review mode: lean · Workflow: standard
Scope signal: S
Specialists: none (lean mode — no specialist delegation)
Blocking items: 0 | Recommended: 4
Summary: All four blockers are closed. The data key moved to an `_sleep` block the
validator skips; the state seam is `rowan.set_stirred()` with a save that writes `state`
only; the loss state is renamed `roused`; the state applies at night only. The rule set
is sound and implementable.
Prior verdict resolved: Yes — 4 of 4 blockers closed

Findings:
- [RECOMMENDED] Acceptance Criteria: AC5 cites "952 checks"; the suite now reports 1969 checks, 0 failures (run 2026-11-25).
- [RECOMMENDED] Detailed Rules: `Rowan.HOME (214,152)` sits 42.05 px from the tent light hole at `(196,114)` with radius 42 — just outside the lit area.
- [RECOMMENDED] Acceptance Criteria: AC1 and AC2 test the same 0.5 boundary.
- [RECOMMENDED] Overview: Player Fantasy is absent (advisory at `standard`).

Reviewed-Content-Hash: design/gdd/sir-rowan.md 9a44134804ad307548c1cceda536b3479029b216
Reviewed-Content-Hash: design/registry/entities.yaml 1a7a9546e8331734acef3fc224b6a672e1cb193b
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/game-concept.md 4d741479964ece0941d0252524d4c232906afa01
Reviewed-Content-Hash: design/gdd/systems-index.md 04269768c635969ba08de210c98bd4541b4fc489
Reviewed-Content-Hash: scripts/core/game_data.gd b2a5735ad5da3595861f27d010ba92137fe086c0
Reviewed-Content-Hash: scripts/core/rowan.gd b4ff9d2971fbcf392b195d5723b73a7409b06ee0
Reviewed-Content-Hash: scripts/core/game.gd 6d7906834f973ab56cdb443675b867020ef938e6
Reviewed-Content-Hash: scripts/core/world_layout.gd 149a1b899ff1d44eba3a3a18206f3cf302936150
Reviewed-Content-Hash: scripts/autoload/save_game.gd 320b85916555a40ffcd5f2066fb7c0e57bfea793
Reviewed-Content-Hash: scripts/autoload/art_library.gd f85774b25dfbb18f476c20ceb27ff6addb29f5c7
Reviewed-Content-Hash: scripts/ui/light_view.gd 7ad627c58111ab6bd7b3532e1d7e842a8b8ba0f2
Reviewed-Content-Hash: tools/aseprite/rowan.lua 71428c6b5daec089bfa2df08787495f38d038469
Reviewed-Content-Hash: data/rowan_orders.json 4f72c440cc8596367e5fbe3c13e97b7c6d661f70
