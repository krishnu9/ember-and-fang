# Game Brief: Pip and the Long Night

> **Reverse-documented from implementation**: written from `scripts/lantern/`
> and `data/lantern.json` on 2026-12-26, on top of commit `b71b217` plus the
> faster campfire healing and longer knockout.
> This records what the code **does**. Lines marked *(guessed)* or
> *(inferred (strong))* were not confirmed by Krishnu. Where this document and
> the code disagree, do not assume the document is the requirement.
>
> The brief for the earlier WASD game is `design/game-brief-wasd.md`. The
> documents in `design/gdd/` and the epics in `production/` describe that game.

## In your words
"player moves the dog around with WASD and clicks to attack - but i'm not sure if that's a good mechanic - open to ideas. challenge and criticize all mechanics/art of this project and make it better."

Chosen from three options: "Click orders, dog carries the light".

After play: "I played it and I sort of liked it. Both the game mechanics and art."

**Pitch:** Your towers can only shoot what the light touches, and your dog carries the light. *(inferred (strong))*

**Genre:** Tower defense with one hero you give orders to.

**Controls:** Mouse. Click the ground to send Pip, a spider to set him on it, a stump to build, a tower to upgrade or sell. `Space` barks, `Esc` pauses, `M` mutes, `F` is full screen.

**Question:** Is deciding where the light goes fun for five nights? *(guessed)*

**Hooks:** Pip's position decides which towers can fire. He cannot light both paths at once. *(inferred (strong))*

## Look and references
- Look: dark forest at night with round pools of light; warm camp, cold woods; unlit spiders are only a pair of eyes. Pixel art at 960x540. Color rules are in `design/art/art-bible.md`.
- References: INTENT UNKNOWN. Krishnu has not named any for this version.
- View: 2D · Camera: fixed, the whole map in one view.

## First minute
By day, a hint says to build on a tree stump, then that towers shoot only what the light touches. The player starts the night. Crawlers come along the west path, and a hint says to click the ground to send Pip and his lantern there. The first spider steps into his light and the towers open fire. *(inferred (strong))*

## Challenge
Wave 2 of night 1 comes from the north, so the light has to move. Weavers disable towers from night 2, Spitters aim at Pip from night 3, Snuffers go for the lamps from night 4, and the Widow comes on night 5. Each spider that gets through costs hearts. Pip is out for 10 seconds when knocked out, and the fire heals him, so pulling him back in time matters. *(inferred (strong))*

## Core loop
- **Day:** spend embers on towers at 11 fixed stumps. Selling refunds everything by day.
- **Night:** three waves on two paths. Move Pip to light targets, bite, bark, free webbed towers, and fetch embers before they go cold.
- **Dawn:** gain 100 embers and 3 hearts, and teach Pip one of three tricks. The next night is harder.

## Goal & fail state
- **Win:** survive five nights and kill the Widow.
- **Lose:** the tent runs out of its 10 hearts. The run is kept as it was at nightfall, so that night can be tried again.

## Features
- [x] Light decides what towers may shoot
- [x] Click orders for Pip, with bite, bark, knockout and healing at the fire
- [x] Four towers with three levels: Arrow, Brazier, Bramble, Lamp Post
- [x] Four more that arrive one at a time, after nights 1 to 4 or at camps 1 to 4 of the Long Night. Chosen by Krishnu on 2026-12-26:
  - Mirror: while Pip's own light touches it, it throws a beam at the path and follows an unlit spider. Lamps do not feed it
  - Owl Roost: keeps one to three dark spiders in sight, so towers can shoot them
  - Bell: shakes webs and Snuffers off the towers around it
  - Catapult: slow stones that take armour off for good, and hit Pip's marked spider lit or not
- [x] Seven spiders: Crawler, Skitterer, Carapace, Weaver, Spitter, Snuffer, and the Widow
- [x] In the dark each spider shows its own pattern of red eyes and a faint edge; signs over a post say if it is webbed, being smothered or out
- [x] Snuffers leave the path to smother lamps; Pip bites or barks them off and relights what they put out
- [x] Five nights of three waves, previewed at the entrance of each path
- [x] Embers that Pip fetches, and one of three tricks each dawn
- [x] Saved runs, retry, title, pause and sound
- [x] Menus that work with the keys, settings for music, sounds and screen shake, and a dawn that says how the night went (`design/ux/`)
- [x] The Long Night: an endless second mode with a camp every five waves, one gift per camp, and waves cleared as the score. Based on `design/gdd/endless-run-rules.md`, without gathering, Rowan's work, Fang Marks or the Splitter

Proposed on 2026-12-26 and waiting for Krishnu's choice, so not Features yet: dawn tricks that change how you play, and arrival sounds for each path.

## Keep
- Empty until Krishnu says what they love. So far: "sort of liked" the mechanics and the art.

## Avoid
- WASD movement and click to attack. Krishnu chose click orders instead.

## Out of scope
- INTENT UNKNOWN. This version has no gathering, merchant, Fang Marks, Sir Rowan orders or endless cycles; whether any should return is Krishnu's call.

## Build order
1. The game as it stands, all `[x]` above.
2. Playtest with one or two people who have not seen it.
3. Whichever proposals Krishnu picks.

---
**Kill condition:** INTENT UNKNOWN.

**Who it's for / what they feel:** INTENT UNKNOWN.

**Games you love / don't:** INTENT UNKNOWN.
