# Art Bible: Ember & Fang

> **Status**: Draft
> **Owned By**: art-director
> **Last Updated**: 2026-11-10
> **Art Director Sign-Off (AD-ART-BIBLE)**: CONCERNS (accepted) 2026-11-10 —
> Sections 1–4, after three gate passes. Pass 1 raised five findings; pass 2
> caught three majors that the first revision introduced; pass 3 confirmed those
> closed and left three one-line contradictions plus two miscited lines, **all
> fixed after the verdict** (the Dawn row handing the fire `ember`, the
> transition grammar blacking out the defeat frame, and D7 instructing the v1.6
> pass to "fix" a title frame that already meets spec). Pass 3's own words: with
> that set fixed, "I would then sign Sections 1–4 off without a fourth full
> read."
>
> Decisions taken this run: **the dog owns `ember`**; **terminal defeat is a cold
> reveal**, not ink-on-black. Remaining gaps are build-versus-doc, logged as
> **D1–D8** under Section 4. Sections 5–9 are not authored — outside this run's
> scope at `workflow: standard`.
>
> **Not covered by this sign-off:** the `win`/victory screen (D8) is a
> concept-doc conflict, not a bible one.

`/art-bible` writes these nine sections in this order and replaces each
section's `[To be designed]` line as that section is approved. A section still
holding its placeholder is incomplete; a later run fills only those.

## 1. Visual Identity Statement

### The one-line rule

> **Warm light is what you protect; cold light is what you must read.**

The anchor said what the colours are — warm camp, cold threat. The rule says
what they are *for*, because that is what settles a question. Warmth is not
decoration on the camp; it is the target of the verb. Coldness is not "the
woods"; it is the channel the player is required to parse.

**Scope, so the rule does not overreach**

- It governs **world art and lighting**. UI chrome inherits the danger channel,
  but its hierarchy is Section 7's problem.
- **Warmth is painted, not lit.** `light_map.gd` punches a radial hole in one
  mask colour: it can reveal brightness, it cannot tint hue. A prop that should
  read warm must be authored warm in its own albedo. No principle below may be
  satisfied by adding a coloured light, because there is no coloured light to
  add.
- **Phases rebalance the axis; they never invert it.** Dawn gold, day neutral,
  dusk purple, night blue. Day is dimmer and less contrasty, never permission to
  make a threat warm.
- **Red is the carve-out.** Red-as-danger applies to **actors and combat
  tells** — enemies, projectiles aimed at the camp, damage tells. Static world
  props keep the palette's red, because a berry node is static, anchored and
  silhouette-legible and cannot read as a threat. The camp's own damage is
  excluded as well: a broken tent is **state, not a tell**, and state is drawn
  in shape and value (Principle 3) — never in red. Firelight may pass through
  gold and orange but never reaches red; danger may be red but its core never
  goes gold or ember. That is why a camp fireball and an enemy's lit eye can
  both read "hot" without being confusable: one is authored to stop short of
  red, the other never reaches gold.

### Supporting principles

#### Principle 1 — Shape first, value second, colour last

*Serves Pillar 1 (readable night pressure).*

**Design test.** When a new asset reads only once colour is applied, or reads
on the sprite sheet but not as a flat black shape, choose the version that
survives in silhouette and one value band — and delete the detail that does
not, rather than thickening the ink or adding a second outline.

**Why.** At 960×540 with three-value shading, a night frame spends most of its
pixels inside `night`, `nightSoft`, `blue1` and `ink`. Colour has almost no
room to differentiate, so shape and value must already have done the work
before hue arrives. The failure-attribution test makes the same demand: "what
hit me?" must be answerable from a shape the player learned on night 1, not
decoded from a colour unique to the thing that killed them. The 1px ink budget
is fixed, so clarity is bought by subtraction.

**Relation to the anchors.** Sharpens anchor 1 from a production requirement
into an order of operations. Leaves anchor 2 intact: a shape problem is never
solved by rescaling.

#### Principle 2 — Expression is spent on the dog; the night stays cold and constant

*Serves Pillar 3 (two hands, two builds); protects Pillar 1.*

**Design test.** When a Fang Mark or upgrade could read either as a bigger
number or as a visible change to Sir Pip's shape, posture or light, choose the
visible change; if neither reads at a glance, reject the mark — the Pillar 3
test, made visual.

**Why.** Pillar 1's tie-break only holds if the two live in different channels.
Threat information is not a choice: the player must read the same cold
vocabulary every night and learn it once. The dog's build is a choice, so it
can afford irregularity and novelty. That is also the only budget by which
night 5's dog can look like a different animal from night 1's without inventing
a palette the game does not have.

**Concretely.** Marks change the dog's silhouette and warmth — a changed bite
arc, a new posture, trailing embers, a stronger glow — never the colour of the
woods. The warm channel belongs to the dog and the campfire. Camp-built towers
may be warm but never hold a steady state brighter than either; a tower may
flash brighter for under ~200 ms on firing, then drop back below them. No warm
enemy, and no warm projectile aimed at the camp.

**Relation to the anchors.** Turns anchor 4 into an allocation rule, with the
enforcement clause it was missing.

#### Principle 3 — The camp's state is drawn in its shape and value, never in a hue or a number

*Serves Pillar 4 (a loss costs the cycle, not the build); method borrowed from Pillar 1.*

**Design test.** When a damaged prop could read through a colour shift or
through a silhouette break, choose the silhouette break — a missing board, a
sagging ridge, a torn flap — and give it exactly one repaired state, not a
health meter. Value may move with the damage (a torn flap hangs a step darker
where it folds); hue may not, and red is never available to the camp. This is
the rule's one statement — Sections 2 and 4 cite it rather than restate it.

**Why.** The night palette is compressed and the mask cannot tint, so a damage
tint has almost no headroom and reads as mood before it reads as state. Shape
and value are where the headroom is. And this is not decoration: Pillar 4 makes
a tent loss rewind to the dawn checkpoint, so the tent's shape is the player's
last warning before the rewind. It has to be legible before the loss, not
narrated after it. Red would also spend the screen's only alarm colour on the
thing the player is meant to repair, which the carve-out above reserves for
actors and tells. One repaired state rather than a meter because the rules model
a single threshold; a meter would promise granularity the game does not have.

**Relation to the anchors.** Sharpens anchor 5 by choosing the channel that
carries it, and ties it to the checkpoint rule.

### Standing of the five anchor principles after Section 1

| Anchor | Standing |
| ---- | ---- |
| 1. Silhouette first | **Sharpened** by Principle 1 into shape → value → colour. |
| 2. Native 2× before upscale | **Unchanged.** A production constraint, not a tie-break. |
| 3. Light tells the phase | **Sharpened** into the rule's phase clause: phases rebalance, never invert. |
| 4. The dog is the light | **Sharpened** by Principle 2 into an allocation rule with an enforcement clause. |
| 5. Every object shows a repair | **Sharpened** by Principle 3 into a channel rule with a checkpoint stake. |

### Worked applications

- *Is the new tower's impact decal orange or blue?* It harms enemies on the
  camp's behalf → warm; but dimmer than the fire and the dog, so it stays below
  them in the brightness hierarchy.
- *Is the Widow's ranged tell red or purple?* Red — if it can hit the camp it is
  danger — and its silhouette must differ from the camp fireball's, or the
  carve-out has bought nothing.
- *Is a berry node red?* Yes. Red-as-danger is scoped to actors and tells; a
  static, anchored node never reads as threat, so the resource keeps the
  palette's red without repainting.
- *How bright can a tower flash?* Brighter than the fire or the dog for under
  ~200 ms on firing, then back below them. The steady hierarchy never moves.

## 2. Mood & Atmosphere

### The mood budget

Mood is not free here. `light_map.gd` reveals brightness through radial holes in
one mask colour and cannot tint hue, so a state cannot say "sad" by going teal
and "tense" by going magenta. **The mask changes coverage, never colour:** its
one RGB is fixed, so every hue shift in the table below is authored into the
world art beneath it, and each mask note is written as coverage and hole
behaviour. Every state is built from **five levers**, and the
rule that keeps them distinct is: **any two states must differ on at least three
levers.** That is the test to run against a screenshot, not a vibe check.

| Lever | What it is | Why it is a lever here |
| --- | --- | --- |
| **Sky band** | The strip of visible sky, its colour and how much of the frame it occupies | The only large flat area the phase can repaint cheaply, and the cheapest state tell at a glance |
| **Mask pressure** | How much of the frame sits under the unrevealed mask — equivalently the radius and count of warm holes | It is the only real lighting control the renderer gives us |
| **Warm count** | How many warm **hero** sources are on screen — the fire and the dog. Tent, brazier and herb holes are the camp's furniture and do not count; a tower muzzle flash is an event, not a source | Section 1 caps this at two steady sources; the number is therefore a strong signal |
| **Value spread** | Lit ground vs shadowed ground, measured in palette-ramp steps | Three-value shading means contrast is bought in steps, not gradients |
| **Silhouette density** | How many tall or moving outlines cross the treeline and mid-field | The only lever that survives a colourblind player or a greyscale screenshot |

**Scales used below.** Energy: **1 dormant, 2 ambient, 3 attentive, 4 urgent,
5 alarmed.** Contrast: **C1 low** (≤2 steps), **C2 mid** (3 steps), **C3 high**
(4–5 steps). A "step" is one entry along a palette ramp (e.g. `night →
nightSoft → blue1 → blue2`).

### State by state

| State | Emotional target | Lighting character | Atmospheric descriptors | Energy |
| --- | --- | --- | --- | --- |
| **Day gathering** | Unhurried competence. The route is a plan, not a threat; the player is provisioning, not surviving. | Late morning. Sun high, shadows short and blue (`blue2` inside `green2`). Sky `sky 8fc5cf` occupying more than a fifth of the frame. **No mask.** Contrast **C1–C2**. | open, sun-bleached, blue-shadowed, dappled, cicada-quiet | **2** |
| **Dusk planning** | Deliberate, faintly anxious. The light is a budget and it is being spent. | Sun below the treeline. Sky band ramps `gold2 → dusk → purple0` downward — authored into the world art, not the mask. The mask enters at low coverage and the campfire hole opens in it. Raking warm rim on west faces. Contrast **C2**, rising. | long shadows, gold slipping, cooling roots, held breath, ink settling | **3** |
| **Night, normal wave** | Watchful, rhythmic tension. The verb is triage: what do I save, in what order. | Full night, moonless blue. Mask at near-full coverage; the ground beneath is authored `blue1`, so it reads blue except where the holes fall. **The two warm holes the composition is about are the campfire and the dog** — the tent and any braziers also carry warm holes, but they are the camp's furniture, not its light — and the fire's radius does not change between waves. Contrast **C3** at the pool edge, C1 inside the pool. | deep blue, cold rim, firelit circles, ink-cut treeline, watchful | **4** in a wave, **3** in the repair window |
| **Night, the Widow** | Alarmed concentration. The screen has one idea and it is her. | Same night base, but the cold shifts `blue → purple` in the world art: `purple0` in ground shadow, `purple1` in the treeline, and the sky band loses `blue4`. Mask coverage rises further, so the fire hole *reads* smaller without its radius changing. Warm share of frame under 8%. Contrast **C3+**. | airless, web-threaded, huge, vertical, blood-eyed | **5** |
| **Dawn resolution** | Exhale and quiet accounting: we are still here, and here is what is left. | Sun at the horizon, raking. Mask coverage opens fast; the sky ramps `sky → cream2` in the world art, and the fire has died to `gold3`, visibly smaller than at night. **Warm is horizontal and low, not pooled.** Contrast **C1–C2**. | wet, smoke, grey-blue morning, salvage, small | **1–2** |
| **Defeat / rewind** | *Cycle 1:* finality, the extinguishing of the run. *Cycle 2+:* not failure — the night is being put back, and the camp will still be there. | **Terminal:** the fire is out and no warm hole survives it — the dog dark if he is in frame, the braziers dead. **Warm count zero.** The tent keeps its hole, but the tent is drawn **cold and desaturated** through it, so what the player sees is a cold object, not a firelit one; the broken ridge and torn flap read as a value edge inside that cold reveal, never as an `ink` fill on `black` (which is roughly 1.1:1 and would be invisible). No enemies in frame, tight vignette. No hue carries the beat: the camp's broken state is shape and value (Section 1, Principle 3), and red stays with actors and tells. **Rewind:** frame frozen, cold desaturated toward `stone0`/`ink`, one ember held at the tent, a single `cream` band wipes the frame. Contrast **C1** (terminal) or collapsing (rewind). | terminal: extinguished, final, silent, cold ash, small / rewind: folded, held, ash-blue, one ember, returning | **0** terminal, **1** with one pulse at the cut |
| **Tent menu / merchant** | Acquisitive calm. A decision with no clock on it. | Night held still. Mask stays but the camera stops; the fire hole sits behind the panel so the panel is silhouetted against warmth. The merchant stands **at the edge of the pool, half in `blue1`** — he has no lantern, because the dog and the fire are the only warm sources (Section 1, Principle 2). Contrast deliberately dropped to **C2** so the UI reads. | lamplit, close, parchment, three cards, quiet | **2** |
| **Title** | Arrival. The invitation before the pressure: a small warm circle in a large cold dark, with one spider already at the edge. The first frame states the contract — what the game is about — before it offers a verb. | Night's grade at rest, one step lighter than gameplay night: mask coverage lowered so the treeline reads as scene rather than concealment, the fire hole open, ambient embers rising, the eyes already open at the treeline. The dog stands clear of the pool as a lit figure — at title he is drawn above the mask, so he is not a light *source* here, he is the one object the mask is not allowed to hide. Title type in `gold`/`cream` on `ink`; the panel is separated from the pool by its own dark fill rather than placed on it. Contrast **C2**, C3 only at the pool edge. | still, firelit, ink-cut, one spider at the edge, held breath | **2** |

*Title differs from Night on: **mask pressure** (lowered coverage vs near-full),
**warm count** (one hero source — the dog is above the mask here, not a hole —
vs two-plus), and **silhouette density** (a composed scene vs a busy one) —
three levers, as the budget rule requires.*

**Implementation note — how the title dog is drawn.** The build draws the dog as
an `FxView` overlay at sim (120,110), above the mask, because `world_view.gd:54–55`
skips him at title and `fx_view.gd:597–598` draws him in the overlay. That
satisfies the row above: he stands clear of the pool and the mask cannot hide
him. This is not a divergence to "fix" — do not convert him to a light hole.
The one real title divergence is the `eye`-red instruction line (D6).

**`win` is not a state.** The build renders a complete victory screen —
"SUNRISE / SIR ROWAN WAKES. THE CAMP HELD." (`fx_view.gd:631–632`, dispatched
at `:54–55`) — but the concept has no victory
(`design/gdd/game-concept.md:200`): cycle 2+ rewinds to a checkpoint and the run
is endless.
This is not dead art; it is a screen that contradicts the design and needs a
decision in the concept doc, not in this bible.

### What makes each state unmistakable

- **Day is the only state with no mask and a large sky band.** Cold lives in
  shadow, not in the air, and warm appears only as gold on lit edges — never as
  a pool. If a screenshot of day contains a circular warm pool, it is wrong.
- **Dusk is the only state where warm and cold are both legible as bands**,
  because the boundary is *in the sky*. It is also the only state where
  silhouette count spikes (towers appearing as ghosts) while the ground stays
  clean.
- **Night's identity is constancy, not drama.** The fire hole does not breathe,
  does not grow between waves, and is not scaled by wave number. The mood of the
  night is that the thing you are protecting does not change.
- **The Widow is night with the cold pushed from blue to purple and the warm
  share halved.** Purple is on the cold side of the axis — it is dusk's own
  colour — so this rebalances the axis rather than inverting it. The tell is
  *proportion*, never hue on the camp.
- **Dawn reverses dusk's direction.** Dusk: light falling, fire growing, embers
  and dust rising, no dew. Dawn: light rising, fire dying, smoke, dew in
  `tealGlow`. Two states with gold horizons are separated by direction of change
  and by what is in the air.
- **Terminal defeat and rewind must never share a frame.** Terminal has no ember
  and no motion; rewind has exactly one ember and one directional wipe. In cycle
  1 the player should feel the difference before reading any text.

### Transition grammar

- **Dusk → night is a cut, not a fade.** The mask closes in one step, because
  the phase rule is categorical: a phase is a state, not a gradient. A long
  crossfade would imply the player can watch the boundary move and plan across
  it.
- **Night → dawn is the only slow transition** (a couple of seconds), because
  the checkpoint is safe and the release is part of the reward.
- **Terminal defeat cuts to the cold frame and holds.** Not to `black`: the tent
  stays as a cold, desaturated shape with the break reading as a value edge
  (Section 2), because a black screen cannot show a broken camp. The void *behind*
  it goes to `black`. **Rewind wipes** with the
  `cream` band — `cream` is information colour, so the wipe reads as a *system*
  event, not weather.
- **Entering the tent menu freezes the frame** rather than cutting away. The
  camp is still there; the camera just stops asking.

## 3. Shape Language

### The read test (applies to every asset proposal)

**Actors are authored at native screen density and drawn 1:1 on the 960×540
canvas** — a sprite's pixel dimensions *are* its screen pixels, so Sir Pip's
24×32 body on a 40×48 cell, the 24×20 spiders, the 48×40 Widow and the 48×56
Rowan are all final on-screen sizes, not authored small and scaled.
**Procedural props are the exception today:** they are drawn in 480×270
coordinates through a painter multiplied by `RENDER_SCALE`, i.e. upscaled 2×,
and that is exactly what the v1.6 pass replaces. **A new prop's goal is actor
density — authored at screen density, 1:1 on the 960×540 canvas — and a prop
authored on the 480×270 grid and doubled fails the native-2× rule in Section 1**,
however good it looks, because it will sit beside 1:1 actors at half their pixel
granularity.

The test is therefore run on screen pixels: an asset passes when it is
identifiable as **flat `ink` on `cream`** at its own native size *and at 50% of
it* (the 24×32 dog at 24×32 and 12×16; the 24×20 spider at 24×20 and 12×10),
then a second time as flat `ink` on `blue1`, because that is the night case. The
50% check tells you whether the shape survives a smaller read — the question a
thumbnail asks — not that authoring at half size is allowed. Because one
authored pixel is now one screen pixel, the 1px ink budget is finer relative to
each sprite than it would be on a doubled grid: the detail ceiling per sprite is
unchanged, but the outline is thinner, so clarity is bought by subtraction
rather than by a heavier border. If it only reads once colour lands, Principle 1
says delete the detail rather than thicken the outline. (Named pillar: **1,
readable night pressure**.)

### Character silhouette: one trait per archetype, placed at the brightest point

The governing idea: **the trait that identifies a character is placed at the
highest-value point of its silhouette.** That way the shape ID and the lighting
hierarchy agree instead of competing, and a night frame does not have to choose
between "what is that" and "what is lit".

| Archetype | The one trait | Why it holds | Pillar |
| --- | --- | --- | --- |
| **Sir Pip** (24×32 body, Shiba knight) | **The ear pair** — two triangular hard points above the shoulder line, one notched asymmetrically | He is the only silhouette in the game with *paired* points above the shoulder at small scale (the tent has a single peak). At night his ears are also his topmost warm pixels, so the ID trait and the brightest pixel coincide. | 3 — the dog's silhouette is the choice surface, so it must be the most legible shape in the game |
| **Spider** (24×20) | **The leg arch** — knees carried above the carapace, legs thick at the root and 1px at the tip | The arch survives at 12×10 where the body does not; the "crown" above the mass is the read. It also separates a live spider from a dead one at a glance. | 1 — the threat is identified by shape learned on night 1 |
| **The Widow** (48×40) | **The abdomen** — mass behind the legs, not above them; legs short relative to the body | She is the only enemy whose centre of mass sits *behind* its legs, so she is asymmetric front-to-back. Scale alone would not be enough; proportion is what makes her a boss and not a big spider. | 1 — the boss must be identifiable in the first frame it appears, without a health bar |
| **Sir Rowan** (48×56, blue cloak, ground at 24,52) | **The held implement** — a single tool breaking the column's outline | He is the only tall narrow human, and the only diagonal in the camp's shape vocabulary. He exists only in day, dawn and menu states, so he never competes at night. | 3 — the human hand is a distinct actor from the dog's hand |

**The stability rule.** Marks may add to the dog's outline — a changed bite arc,
a raised hackle, trailing embers, a new posture — but **no mark may split,
occlude or replace the ear pair, and no mark may add an outline mass larger than
the head.** Without that, night 5's dog stops being recognizable as night 1's
dog, and Principle 2 spends the expression budget on confusion. Expression goes
into the middle of the silhouette and the warmth; identity stays at the top.

**Sir Pip's action frames.** The attack, hurt, bark, eat and KO poses keep the
same 40×48 cell, the same 1px ink, and the asymmetric ear pair intact in every
frame. No pose may draw red. The dog stays the brightest warm shape in the frame
except when KO'd, where he loses the hero slot by design (Section 3, hero vs
supporting). Dropping the sword and buckler in the KO frames is a pose, not a
new prop; both return when he stands.

### Environment geometry: grown vs made

One rule settles almost every new environmental asset: **nature is continuous
vertical; the camp is stacked horizontal bands.**

- **Grown:** conifers are unbroken vertical masses, trunks run to the top of the
  frame, foliage is one continuous silhouette. Nothing grown has visible courses
  or tiers.
- **Made:** the tent's panels, the arrow tower's masonry courses, the bramble
  tower's three tiers — every built thing reads as horizontal bands stacked
  upward.
- **Why it works:** at night, towers and trees can share a tall-hourglass
  silhouette and still be told apart, because the *internal structure* differs.
  It also gives an artist a test that needs no colour.
- **The treeline dominates the frame edge** because it is the darkest value
  available (`green0`/`green1`) and it does the framing. It is also the place
  where nothing is safe, so it should be the most monotone area on screen — no
  berries, no props, no detail that invites a second look.
- **The clearing is one broad flat field** on a single module with wide,
  low-contrast paths. Paths are the only strongly curved element in the world,
  and they stay low-contrast so the route is legible without competing with
  actors.
- **Vertical layering, and the one exception:** sky band, treeline, mid-field,
  ground plane. Objects do not straddle layers — **except towers, which cross
  sky and treeline on purpose.** That exception is the eye's anchor: the one
  thing allowed to break the frame is the thing the player built.

### UI shape grammar: the ledger, not the camp

The HUD gets a **separate formal language** rather than echoing the world, for a
Gestalt reason: a HUD that reuses the camp's organic arcs competes with the
campfire pool, which is the one shape the player must never confuse with chrome.

- **Orthogonal.** Rects on a grid, 1px `ink` borders, `cream` rule lines, flat
  fills. No organic curves.
- **Circles are light.** The filled circle belongs to the light mask and the
  fire. The UI never uses one. Range indicators are 1px *dashed* rings — dashes
  read as measurement, not as a light pool.
- **A 45° clipped corner means "you can act here."** Reserved for buttons and
  cards. World diagonals stay rare: held tools and spider legs only.
- **Resource icons are the node silhouettes**, not abstract glyphs, so
  recognition transfers from the world at no learning cost: stump, rock facet,
  berry cluster, leaf pair.
- **Icons are 16×16 authoring, 1px outline, three values**, and must pass the
  same flat-ink read test as sprites.
- (Named pillar: **2, a two-clock economy** — if the player cannot instantly say
  which resource a price is in, the trade is not readable.)

### Hero versus supporting shapes

**At night, exactly one warm hero and one cold hero are permitted per frame.**

- **Warm hero: the dog, always, in every night frame whose warm channel is
  alive.** Anchor 4 is a test, not a preference: if Sir Pip is not the brightest
  warm shape in the frame, the frame fails. The fire may be large and warm; it
  never outranks him on peak luminance. This is the steady-state hierarchy — a
  tower's sub-200 ms flash (Section 1) is an event, not a hero.
- **A downed dog is the one designed exception.** When he is KO'd his light hole
  shrinks to a fraction of its radius, and that darkness *is* the signal — a
  downed dog who still out-glowed the fire would read as active. He stays in
  frame; what he loses is the hero slot. For the length of the KO the warm hero
  passes to the fire, and the rule above resumes the moment he is up.
- **How the ranking is authored, given an untintable mask.** Rank lives in
  albedo, because the mask only decides how much of the authored art is
  revealed, and it is judged on the final composited frame. `ember ffd27a` is
  **the dog's value**: his lit side takes it at top value — the brightest warm
  pixel in the frame — and his hole must reveal it at the same strength the
  fire's hole reveals the fire, or the mask flattens the ranking however the
  sprites are painted. The fire is authored down to `gold f0b64a` at its core
  and `orange2` on its outer ring, with its glow set so the composited fire
  stays under the dog's lit side. The fire is therefore the largest warm mass;
  the dog is the brightest warm pixel — peak value, never warm area.
- **The fire is the frame's anchor, not a second hero.** It is the stable centre
  the composition protects: the eye path, the tent's framing and the arrival
  lane are composed around its pool. Only when the dog is **absent from the
  frame** — a tent menu posed away from him — or **unavailable as a hero** — a
  KO, where he is present but dark — may the fire take `ember` at its core.
  Terminal defeat is neither: it has no warm channel at all (Section 2), so the
  fire is out and takes nothing. In any frame where he is up, the fire is the
  second warm.
- **Cold hero:** the nearest threat. The Widow earns hero status by **scale,
  asymmetry and the eye cluster**, never by warmth — she is the proof that the
  hierarchy has two channels (Section 1, Principle 2).
- **Supporting shapes surrender contrast.** They stay within two value steps of
  the ground they sit on. Heroes break it by four or more. That is the whole
  hierarchy, and it is measurable in a screenshot.
- **The camp props never take the hero slot.** They are supporting at noon
  (daylight gives them no light of their own) and prominent at 2 a.m., when they
  stand inside warm pools — the same tent is background and then a lit object
  with weight. Prominent is not heroic: the warm hero is the dog in every frame
  he is up, and no prop competes for it. This is not inconsistency; it is
  Principle 3 doing its job, because the tent's silhouette break is the warning
  that a rewind is coming. (Pillar **4**.)
- **The eye path is designed, not incidental:** dog → the fire's pool → the
  nearest threat → the empty edge. The brightest warm pixel is the first
  fixation, so the dog opens the path (anchor 4); the pool holds it, the threat
  earns it next, and the last thing the eye lands on is the direction it should
  worry about. (Pillar **1**.)

## 4. Color System

### The seven primaries

Seven families carry meaning. Everything else in `palette.gd` is a **supporting
family** — structure, material or event colour — and must never be asked to
signify on its own.

| # | Family | Hex anchor | Meaning in this world | Where it lives | Forbidden |
| --- | --- | --- | --- | --- | --- |
| 1 | **Night** | `night 141a2e`, lit step `blue1 243252` | **The read channel.** "This is what you must parse." | Night ground, sky, the unmasked world | Never on the camp's lit side; never on anything that must read as protected |
| 2 | **Ember / gold** | `ember ffd27a`, `gold f0b64a` | **What you protect.** `ember` is the dog's value; `gold` is every other warmth | **`ember`:** the dog's lit side; the fire's core *only* in frames where he is absent or KO'd; and the single held ember at the tent during a rewind (Section 2), which is the one case where `ember` appears without him. **`gold`:** the fire's core whenever he is up, plus the fire's body, tower muzzle during the under-200 ms flash | Never enemies, never projectiles aimed at the camp, never a UI fill. Never the fire's core at `ember` while the dog is upright — that is the hierarchy failure Section 3 defines |
| 3 | **Ink** | `ink 171221`, `black 07060c` | **The cut.** Every silhouette boundary; the void past the treeline | 1px outlines, treeline deepest value, UI panel fill, terminal defeat | Never as interior fill inside a warm pool at night (it collapses the pool's read) |
| 4 | **Cream** | `cream f4e3c1`, `cream2 e2cba0` | **Made things and stated things.** Craft, paper, text | Carved-wood highlights and rims, UI panels and text, dawn and day sky | Never as a **field** inside a fire pool or the night world — a 1–2px carved highlight or rim is not a field, and is the only way cream legitimately enters a pool; never as a large world field at night |
| 5 | **Danger red** | `red d9514e`, `red2 9c3644`, `eye ff4d5e` | **Actors and tells.** Something is about to do something to you | Enemies, projectiles at the camp, damage tells | Never static props (except berry nodes, Section 1); never the camp's state (Section 1, Principle 3); never UI decoration, never a repair or health state |
| 6 | **Living green** | `green2 2c4a33` → `green6 8bbd72` | **Things that grow back.** Regrowth, food, the day side of the economy | Foliage, grass, dawn regrowth | Never a "safe" or "go" signal; never on stone or worked wood |
| 7 | **Water teal** | `teal 5cb7a4`, `tealGlow 8fe6c7` | **Cool that heals.** The marsh's gift, dew, recovery | Herb nodes, water, heal tells, dawn dew | Never a UI "confirm"; never used as reassurance mid-combat |

**Supporting families, and their one job each:** `stone0–4` = built architecture
and neutral mass; `dirt`/`brown` = the route and the wood economy; `web c9c3d6` =
the Widow's threads; `purple0–5` = **event colour** — dusk sky, the Widow, web
shadow, and nothing else. Purple is the one family allowed to carry meaning
without being a primary, precisely because it appears only as an event: it never
means information, safety or reward. `dusk`, `sky`, `whiteDim`, `moss`, `fern`,
`cream3` are mixers, not signals.

### Semantic usage

| Signal | Colour | Shape / non-colour backup | Sound | Forbidden |
| --- | --- | --- | --- | --- |
| **Danger** | `red`, `red2`, `eye` | Actor silhouette, motion, ink-outline pulse | Mandatory distinct cue per attack tell (requirement handed to `audio-director`; this bible does not specify the cue) | Red on anything static |
| **Safety** | **No colour.** Warmth, low contrast, and the *absence* of red | The fire's steady radius; the dog present | Fire loop | No "safe green" — deliberately refused, which also dodges the red/green failure |
| **Reward** | `gold` on arrival, `cream` rim on a chosen card | Upward motion of the pickup; card rim, not a glow | Pickup cue | Ember as a UI fill |
| **Resource** | Fixed four: wood `brown2`, stone `stone2`, berries `red`, herbs `teal` | Node silhouette always bounds the colour | Node-specific cue on gather | Resource hue anywhere it is not a node or a price |
| **Information** | `cream` / `whiteDim` on `ink` | Ledger grammar, 1px rules | — | Red, green or teal as information |
| **Loss / camp state** | **No hue.** Shape and value only (Section 1, Principle 3) | Missing board, sagging ridge, torn flap; exactly one repaired state | Breakage cue | A tint, a meter or a number |

Cream-on-ink is the only body-text pairing permitted (roughly 13:1); `gold` on
ink for emphasis (roughly 10:1). Re-check both on implementation.

**Sir Pip's buckler never takes red.** The rim is `gold`, the face `gold2`, the
boss `ember` on every frame, including the gear dropped on the ground in the KO
frames. A red buckler would read as a danger tell on the protected actor. The
hit response stays the white flash, not a red tint.

### Temperature rules per phase

| Phase | Warm side | Cold side | Contrast | Rule that must hold |
| --- | --- | --- | --- | --- |
| **Day** | `gold` on lit edges only; no pool | `sky` above, `blue2` in shadow | C1–C2 | Warm is authored into edges, never revealed by a hole |
| **Dusk** | Sky band `gold2 → orange2`; fire beginning | `dusk → purple0` taking the treeline | C2 | Warm and cold are both legible as bands, in the sky |
| **Night** | Fire and dog only; steady | `night`/`nightSoft`/`blue1` | C3 at pool edge | The fire's radius is constant across waves |
| **Title** | Fire hole open; dog drawn above the mask | `night` at reduced coverage | C2 | The dog is not hidden by the mask; the title panel is separated from the pool by its own fill |
| **Widow** | Same two sources, smaller *share* of frame | `blue → purple0/purple1` | C3+ | Cold changes hue within its own side; the camp never changes |
| **Dawn** | Raking `gold` low and horizontal; fire dying to `gold3` | `sky`, residual `blue3`, dew `tealGlow` | C1–C2 | Warm is directional, not pooled |
| **Tent menu** | Fire behind the panel | `night` dimmed | C2 (lowered) | The merchant has no lantern; he is lit by the existing hole |
| **Defeat** | Terminal: none (one ember only on rewind) | `ink`, `black`, `stone0` | C1 | Terminal goes to zero warmth; rewind holds exactly one ember |

**Per area:** the treeline is the darkest region on screen (`green0`/`green1`)
and the most monotone; the clearing is mid (`dirt3–5`, `green4–5`); the camp
interior is the only warm-dominant area; marsh is `teal`/`teal2` and stays dim;
worked stone is `stone0–4` and never warm except where a fire hole falls on it.
No terrain area may out-brighten the fire's inner ring at night; actors are
ranked separately by Section 3, where the dog is the top warm.

### The UI palette, and where it diverges

| Divergence | Rule | Reason |
| --- | --- | --- |
| **Brightness ceiling lifted** | UI may use `cream`/`white` at full value on `ink`; the world at night may not, except the dog's `ember` and the fire's `gold` core | The HUD is screen-space and always lit; it must not have to fight the mask |
| **Ember refused** | UI never uses `ember ffd27a` as a fill; `gold` appears only as a 1px rule or text | The fire sets the world's warm ceiling and owns its largest warm mass, but the dog is the one shape above the fire's core — the brightest warm pixel in any night frame he is up in (Section 3). Chrome that matched the ceiling would compete with the thing the player protects |
| **Red scoped** | UI red is danger only — never loss, never "cancel", never decoration | Section 1's carve-out extended to chrome, and the camp's own state has no hue to spend |
| **No dithering** | World dithers at pool edges; UI stays flat | Dither reads as atmosphere; the ledger must read as a statement |
| **Grey allowance** | UI alone may use `whiteDim` and `web` for secondary and disabled states | The world has no grey semantic; the UI needs one |
| **Teal refused as confirm** | Confirm is `gold` rule + cream text | Teal already means herbs and water; a second job would tax a colour the player must learn from the world |
| **No health bars on camp props** | Camp state is shape, per Principle 3 | A meter would promise granularity the rules do not have |

### Colourblind safety: the pairs that can fail, and their backups

The design is already halfway safe because Section 1 spends colour on mood and
puts meaning in shape. The remaining risk is four pairs, plus one deliberate
collision.

| Failing pair | How it fails | Shape / icon backup | Icon / sound |
| --- | --- | --- | --- |
| **Danger red vs living green** | Deuteranopia and protanopia compress both to mid-value olive/brown; at night the value floor makes it worse | Danger is *only* on actors and tells, which carry motion, leg shape and a 1px ink pulse; berries get a three-lobe cluster with a visible stem and sit above the ground line | Every attack tell gets a distinct cue — mandatory, not optional |
| **Teal herbs vs green ground** | Tritanopia and deuteranopia both flatten teal toward grass green | Herb nodes are tall with a Y-shaped leaf pair and cluster in threes; `tealGlow` tips are *lighter* than any `green6`, so the read is luminance-safe | Gather cue differs from berry cue |
| **Gold / ember vs cream** | Not a hue failure — a luminance one. Both are bright; the danger is a cream **field** sitting in a fire pool and erasing the pool's edge | Hard rule: **no cream field may sit inside a light pool, and no cream field may fill the night world.** Highlights and rims are the exception and the only cream a pool may contain — 1–2px, edge-following, never filled. Pool rims are `orange2 → gold3` and always `ink`-edged, so warmth has a hard boundary. The dawn sky's `cream2` horizon and the day sky are world fields and stay legal | Fire is the only animated warm |
| **Night blue vs Widow purple** | Tritanopia and monochromacy compress the cold family; the boss can read as "more night" | Scale plus asymmetry: she is the only back-weighted silhouette, she brings `web` lines across the frame, and her eye cluster is 2–3px of `eye` with one `eyeGlow` pixel | Boss cue on entrance |
| **Danger red vs berry red** *(deliberate collision)* | Same hue, opposite meaning — the Section 1 carve-out | Berries are static, land-anchored and never animate; danger is always in motion and carries the ink pulse. Test: a berry node that starts moving is a bug, not a threat | — |
| **Wood brown vs dirt ground** | Protanopia flattens brown into the path | Wood nodes are vertical stumps showing end-grain rings (a circle read); ground is horizontal and ringless | Gather cue |

**Process rule that makes the table enforceable.** Every new asset is reviewed
twice before approval: once in **greyscale** (the Principle 1 test) and once
through a **deuteranopia and protanopia simulation**. If an asset's *meaning*
changes when hue is removed, it fails and needs a shape, icon or sound backup —
not a different hex. And the danger channel must always be redundant across
three channels: **colour, motion, sound.** At night, colour is the weakest of
the three, so motion and sound are carrying the load, and an asset that signals
danger by hue alone is rejected at review.

### Known divergences from the current build (v1.6 work list)

Sections 1–4 specify the **target**. The build does not match it yet in the
places below. Each was verified against the code during the AD-ART-BIBLE gate;
none is a documentation error, and none can be fixed by editing this bible.
D7 is listed for the opposite reason — it is **not** a divergence, and is
recorded so a later pass does not "fix" a title frame that already meets the
spec.

| # | Divergence | Where | What the bible requires |
| --- | --- | --- | --- |
| D1 | **Resolved 2026-12-23** — `light_view.gd`: he is revealed at `0.98`, radius `54`, with his own glow. The KO hole is unchanged. Was: The dog's light hole reveals his art at intensity `0.72` and radius `44` (`18` when KO'd). Every other warm hole out-reveals him — tent `0.80`, braziers `0.85`, fire `0.98` — and the fire also gets an additive glow the dog never receives. | `scripts/ui/light_view.gd:31–34`, `:52–53` | Section 3: the dog's hole must reveal at the same strength as the fire's, so his `ember` lit side is the brightest warm pixel. Until this changes, the hierarchy in Section 3 is not achievable however the sprites are painted. The fix must raise the dog's reveal, not lower the camp's. |
| D2 | The fire's core is authored `ember`, and the fire ramp's brightest step is `ember`. | `scripts/art/art_builder.gd:303`, `:575` | Section 4: `ember` is the dog's value; the fire's core is `gold` whenever he is up, and `ember` only when he is absent or KO'd. |
| D3 | The fire hole is emitted unconditionally, including at gameover, so terminal defeat still reveals a live fire. | `scripts/ui/light_view.gd:31` | Section 2: terminal defeat is warm count zero. The fire hole must be suppressed, and the tent drawn cold and desaturated through its own hole. |
| D4 | **Resolved 2026-12-23** — the stakes are wood tones and the totem band is blue. Was: The campfire's level-1 stake ring is painted in `red2`/`red` — a static camp prop, and a visible upgrade state, in the alarm colour. | `scripts/art/art_builder.gd:332–333` | Section 4: red is actors and tells only; a static prop may not carry it, and a camp upgrade state may not be red. |
| D5 | The defeat screen titles "THE CAMP HAS FALLEN" in `eye` red. | `scripts/ui/fx_view.gd:634` | Section 4: UI red is danger only, never loss. Loss is shape and value. |
| D6 | **Resolved 2026-12-23** — the line is `cream`. Was: The title screen colours the instruction line "NIGHT - DEFEND THE TENT" in `eye` red. | `scripts/ui/fx_view.gd:617` | Section 4: UI red is danger only — a section label is information, which is `cream`/`whiteDim` on `ink`. |
| D7 | *(not a divergence — recorded so it is not "fixed" by mistake.)* The title dog is drawn as an `FxView` overlay at sim (120,110) above the mask, because `world_view.gd:54–55` skips him at title. That already satisfies Section 2's Title row: he stands clear of the pool and the mask cannot hide him. | `scripts/ui/world_view.gd:54–55`, `scripts/ui/fx_view.gd:597–598` | No action. Do not convert him to a light hole. |
| D8 | A complete victory screen is drawn — "SUNRISE / SIR ROWAN WAKES. THE CAMP HELD." — while the concept has no victory state. | `scripts/ui/fx_view.gd:631–632`, dispatched at `:54–55`; `scripts/core/game.gd:2476` shows the `win` phase exists; `design/gdd/game-concept.md:200` is the "no victory" rule | Not a bible question. This needs a decision in `design/gdd/game-concept.md`: either the concept gains a victory, or the screen is removed. |

## 5. Character Design Direction

[To be designed] — the player character's visual archetype, how players tell
enemies, NPCs and allies apart at a glance, expression and pose style, and how
much detail survives at game camera distance (LOD philosophy).

## 6. Environment Design Language

[To be designed] — architectural style and its tie to the world's culture,
texture philosophy (painted, PBR or stylised, and why), prop density rules per
area type, and environmental storytelling guidelines.

## 7. UI/HUD Visual Direction

[To be designed] — diegetic versus screen-space HUD, typography (personality,
weight, size hierarchy, minimum readable size), iconography style, UI animation
feel, and any art-direction versus readability conflict and how it was decided.

## 8. Asset Standards

[To be designed] — file formats, naming convention, texture resolution tiers,
LOD levels, export settings, and the engine's hard limits (poly budgets per
asset category, texture memory, material slots). Where an art preference and a
technical limit disagree, record both and the trade-off chosen.

## 9. Reference Direction

[To be designed] — 3–5 references (games, films, art styles or artists). For
each: the specific element to take from it, and what to avoid so the result
does not read as a copy.
