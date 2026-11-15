# World Renderer — Review Log

## Review — 2026-11-11 — Verdict: MAJOR REVISION NEEDED
Review mode: full · Workflow: standard
Scope signal: L
Specialists: game-designer, systems-designer (turn-limited; formulas verified in-session), qa-lead, godot-specialist, ui-programmer, performance-analyst, creative-director
Blocking items: 19 | Recommended: 14
Summary: The depth goal and the `(y, rank, x, id)` sort skeleton are sound; F1–F4 all compute correctly. The new canopy layer is not sound — the six fixed passes make every crown draw behind every actor and every fringe in front, so the model cannot deliver the depth promise in the Overview. Health bars sit under the night mask and use the wrong units and a palette the art bible forbids. The id contract, the migration inventory, the alpha rule and the acceptance criteria each need one rewrite pass.
Prior verdict resolved: First review

Findings:
- [BLOCKING] R16 — the canopy split cannot create per-actor depth: two surfaces at one `y` share a sort key; fixed passes 3/5 give one global result
- [BLOCKING] R17 — the accepted fringe blink lasts the whole rectangle overlap (0.5–1.5 s per plant), at full value, at the player's focal point
- [BLOCKING] R17/R23/VR5 — the fringe extent is defined twice; the 6-px rise makes the "draw at its 6-pixel rise" fallback a no-op
- [BLOCKING] R4 — moves the Widow's web telegraph under every actor; a Pillar 1 attack tell
- [BLOCKING] N9 — "only two alphas" deletes the hurt flash, invuln flash, dash echoes, web telegraph, enraged tell and all ground shadows
- [BLOCKING] R20/UI-1/UI-7 — bars draw in WorldView, below LightView, so the night mask darkens them when they matter most
- [BLOCKING] UI-2 — bar numbers are simulation units relabelled as render pixels; every bar halves if implemented literally
- [BLOCKING] UI-5 — contradicts art-bible `:439`, `:442`, `:443`, `:478`; `green4` at every health breaks all four
- [BLOCKING] UI-3 — misses the `broken` guard; a broken tower draws an empty bar over the rubble
- [BLOCKING] R9/F1/AC-10 — per-kind ids collide across kinds; `prop` has no id row; the total order survives only via distinct ranks
- [BLOCKING] R14 — names 2 call sites; there are 11 plus a direct `draw_texture` at `:196`, plus pre-rounding at `:123-124`, `:175`, `:184-185`
- [BLOCKING] R10/AC-7 — `_blit_at` cannot express the KO dog's 90° rotation that N8 permits
- [BLOCKING] R24 — the 128-slot buffer is not implementable in GDScript; the ten populations sum to 115, not 114
- [BLOCKING] R11/R15/R23/AC-6 — "assert at load" is stripped in release builds
- [BLOCKING] F4 — `bounds(f)` is ambiguous between a load-time value and a per-frame `Image` scan
- [BLOCKING] R25 — "roughly 1% of a frame" has no cost model; `c ≈ 1.39` is the generic quicksort constant; `N = 91` is unexplained
- [BLOCKING] AC-3/AC-7 — verified by source inspection; swapping background/ground passes every criterion
- [BLOCKING] AC-6/AC-7/AC-9/AC-10 — not testable as written (`assert()` aborts; no named observable; 50-run test is vacuous)
- [BLOCKING] AC coverage — nine rules have no AC, including R21's title guard
- [RECOMMENDED] R8 — the "why" column claims depth semantics that `y`-dominance cannot deliver
- [RECOMMENDED] R18 — the campfire and tent-edge rects are not integer rects; RC2 protects them only against fringes
- [RECOMMENDED] GF1/GF2 — "flips once" contradicts "no hysteresis"
- [RECOMMENDED] RC5 — a 6-px band at the feet cannot hide the §3 ear trait
- [RECOMMENDED] R22 — frame-scoped rule is wrong; a painter leak persists across frames; `draw_set_transform` uncovered
- [RECOMMENDED] VR11/N2 — cannot be enforced per texture; it is a node property plus a project setting
- [RECOMMENDED] R12 — the flip-about-anchor moves the rabbit (implied anchor `(8,16)` on an 18-wide texture)
- [RECOMMENDED] R20 — does not say where the overlay obtains its bar records
- [RECOMMENDED] UI-2 — "4-pixel ink border" describes a shape the code does not draw; no enemy-bar height
- [RECOMMENDED] UI-5 — the notch is unimplementable as written ("1-pixel", edge, origin, `0.4·16 = 6.4`)
- [RECOMMENDED] AC-5/AC-8/AC-12 — no staging harness named; filenames hardcode the design date
- [RECOMMENDED] AC-12 — "two consecutive frames" is unreliable evidence under web throttling
- [RECOMMENDED] — `queue_redraw` (`main.gd:69`) is an unrecorded dependency
- [RECOMMENDED] Tuning Knobs — absent (advisory at `standard`); the 6-px rise is the most player-facing number

Documentation corrections (one pass, not blocking):
- Summary `:12` says `(y, kind, x)`; R5/R6/F1 say `(y, rank, x, id)`
- R24 = 115, title phase = 113
- R20 says "after all six passes"; bars are pass 6
- F2 gives `w, h` as 16–64; R11 measures tower art at 128×192
- F4 gives `|P|` as 1–4; the "no protected rect" edge case is valid
- The KO protected rect is in simulation units inside a render-pixel table
- R21's line references are off by one
- R4 states the gather ring lives in `fx_view.gd`; it is drawn at `world_view.gd:70`
- `systems-index.md:100` lists system 30 as depending on 21; this GDD lists 30 as upstream

Reviewed-Content-Hash: design/gdd/world-renderer.md 3ba8df4aa16a6cdb75c533c510c771fe0cd47911
Reviewed-Content-Hash: design/registry/entities.yaml 1a7a9546e8331734acef3fc224b6a672e1cb193b
Reviewed-Content-Hash: .claude/skills/design-review/SKILL.md a63d8fba9b7142eeb43791f061e2e1533c429b43
Reviewed-Content-Hash: design/gdd/game-concept.md 31cb58cbb78c80c173ba529b7ed8e15339817c32
Reviewed-Content-Hash: design/game-brief.md f733f35974f2e4fa6e67588f85d975c5afc24967
Reviewed-Content-Hash: design/art/art-bible.md 7a3007f9d6721f91ce7cb3310dd61e433e4cf9b6
Reviewed-Content-Hash: design/gdd/systems-index.md 081c0faac0151450a7f91fdf45acba5c793d859c
