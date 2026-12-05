---
name: spritecook-pixel-pipeline
description: "Generate pixel-art candidates with SpriteCook or Gemini, batch them from a project-local incoming folder, clean the chosen image in Aseprite, and integrate and verify it in Godot."
metadata:
  short-description: "Batch pixel art from generation to Godot"
---

# SpriteCook Pixel Pipeline

Turn a visual target into a game-ready pixel-art asset. The default workflow is batch-assisted: the skill prepares short prompts and folders, the user manually pastes into Gemini and downloads into `art/incoming/`, and the helper handles naming, background removal, scaling, and comparison.

The deliverable is not a generated image. It is a style-matched candidate that survives Aseprite cleanup, Godot integration, and an in-game visual check.

## Fast Path

Run the helper from the installed skill:

```sh
SKILL="${SPRITECOOK_SKILL_DIR:-$HOME/.codex/skills/spritecook-pixel-pipeline}"
"$SKILL/scripts/run.sh" start tower_bramble:3 --gemini-skill ember-fang-sprite-forge --open
```

When using the repository copy directly, set `SPRITECOOK_SKILL_DIR="$PWD/skills/spritecook-pixel-pipeline"` first.

`start` creates `art/batches/<batch>/`, writes two short prompts, copies the first prompt, and opens Gemini. It does not download or generate anything.

Then:

1. Set Gemini’s download destination to `<project>/art/incoming/`.
2. Paste each prompt from `art/batches/<batch>/prompts.txt` into the Gemini skill.
3. Download the generated candidates into `art/incoming/`.
4. Run:

   ```sh
   "$SKILL/scripts/run.sh" ingest --open
   ```

   This picks up new downloads, removes the magenta background and corner sparkle, crops and scales with nearest-neighbor, centers the asset on the target canvas, and creates:

   - `art/candidates/<batch>/a/working.png`
   - `art/candidates/<batch>/b/working.png`
   - `silhouette.png` for each candidate
   - `contact-sheet.png` for quick comparison

5. Open the chosen `working.png` in Aseprite.
6. Clean it, save the `.aseprite` source, and export the cleaned PNG.
7. Install it only after approval:

   ```sh
   "$SKILL/scripts/run.sh" finish --pick a --source <cleaned.png> --install --test
   ```

   Omit `--install` first if you want to stage and inspect.

The helper is generation-source agnostic. SpriteCook MCP assets can be downloaded into the same `art/incoming/` folder and ingested through the same path.

## Operating Contract

- Work on one batch or one coherent asset family at a time.
- Treat the local batch helper as the default path when the user is manually pasting into Gemini.
- Keep all staging inside the project under `art/`. Do not use macOS `Downloads` as the intake folder; it is privacy-protected and harder for tools to read.
- Generate several candidates, then choose. Do not integrate the first output.
- Treat Aseprite cleanup as required. Aseprite’s trial build cannot save files; if the executable reports a trial version or a save error, stop and tell the user a licensed Aseprite or another editor is required.
- Preserve existing art and source files. `finish --install` creates a backup, but still inspect the destination before replacing shipped art.
- Judge art at native pixel size and at the size it will occupy in the game. A pretty preview at 4x can fail at 1x.
- Keep provenance in `batch.json` and `candidate.json`: source filename, source hash, working hash, dimensions, bbox, scale, and cleanup counts.
- Never store signed URLs, upload tokens, API keys, or credentials in project files or chat output.

## Preflight

1. Find the Godot project root (`project.godot`). If absent, use the current directory and tell the user.
2. Confirm the target asset, tier, target size, anchor, palette, view, and destination path. The helper has common Ember & Fang sizes and tower destinations built in.
3. Confirm `art/incoming/` exists and is the browser’s download destination.
4. Confirm the Aseprite executable:

   ```sh
   command -v aseprite || test -x /Applications/Aseprite.app/Contents/MacOS/aseprite
   ```

   A trial build cannot save. Do not claim the pipeline is complete if the editor cannot save.
5. The helper resolves Pillow through `scripts/run.sh`: it uses an installed Pillow first, then `uv run --with pillow`. If neither is available, tell the user to `python3 -m pip install pillow`.

When working in this repository, read [references/ember-and-fang.md](references/ember-and-fang.md) for exact paths and commands.

## Stage 1: Start a Batch

The helper accepts an asset or `asset:tier`:

```sh
"$SKILL/scripts/run.sh" start tower_bramble:3 \
  --gemini-skill ember-fang-sprite-forge \
  --open
```

Important options:

```text
--subject "tier-3 bramble tower"
--size 128x128
--anchor 64,88
--dest assets/sprites/tower_bramble/lv3_0.png
--variants 2
--gemini-skill ember-fang-sprite-forge
--open
```

The generated prompts are intentionally short. The Gemini skill owns the full style lock, reference rules, and candidate-review rubric. The local prompt only identifies the asset, variant, target canvas, and magenta background.

### If generating through SpriteCook instead

Use the SpriteCook MCP tools as before. Download each chosen `sprite_url` into `art/incoming/` and run `ingest`. When the dedicated SpriteCook skills are available, also load `spritecook-workflow-essentials` and `spritecook-generate-sprites`; they remain the source of truth for model availability, credits, async jobs, and asset manifests.

Prompt recipe for either source:

> `[subject and gameplay role], [single view/angle], [pose], [silhouette requirement], [palette/materials], crisp pixel art, isolated on transparent or flat #FF00FF, no text, UI, scene, or anti-aliasing`

Generate one subject per image. For a family, keep style references constant and vary one design axis.

## Stage 2: Ingest and Compare

Run:

```sh
"$SKILL/scripts/run.sh" ingest --open
```

The helper:

- ignores downloads older than the current batch
- takes the required number of new images in download order
- removes the magenta background
- clears the bottom-right Gemini sparkle
- removes any remaining magenta residue without touching the project’s purple palette
- crops to visible content
- fits the content to the target canvas with nearest-neighbor scaling
- centers the result on a transparent canvas
- writes a working PNG, a silhouette, and a contact sheet

Review the contact sheet at 1x and 4x. Reject candidates with:

- an unreadable solid-black silhouette
- the wrong perspective or facing
- clipped ears, weapons, legs, or tower tops
- a broken or inconsistent outline
- anti-aliased or smooth edges
- extra objects, text, UI, scenery, or shadows
- a detail level or palette that does not match the approved anchors

Choose one candidate before opening Aseprite.

## Stage 3: Clean in Aseprite

Open the chosen working PNG at native size. Use:

- RGBA color mode
- nearest-neighbor display
- a 1x1 pixel grid
- 4x or 8x zoom for edge inspection

Cleanup checklist:

- remove stray pixels and any remaining magenta fringe
- restore a continuous pixel outline
- simplify noisy clusters that become mud at game scale
- reduce colors toward the project palette
- crop or pad deliberately; keep the required transparent margin
- scale only by integer factors with nearest-neighbor sampling
- for animation frames, check silhouette and outline stability across every frame

Save the editable `<name>.aseprite` source next to an exported cleaned PNG. Do not ship only the generated download.

## Stage 4: Integrate and Verify in Godot

Stage without replacing project art:

```sh
"$SKILL/scripts/run.sh" finish --pick a --source art/candidates/<batch>/a/cleaned.png
```

When approved, install with an automatic backup and run the test runner:

```sh
"$SKILL/scripts/run.sh" finish --pick a --source art/candidates/<batch>/a/cleaned.png --install --test
```

`finish --install` copies to the destination recorded in `batch.json` and backs up an existing file under `art/backups/`.

After install:

1. Check the texture dimensions and import result.
2. Update the sprite registry, anchor table, or loader if the size or identity changed.
3. Run the full test runner if `--test` did not already do so.
4. Capture the same game state before and after.
5. Inspect silhouette, contrast, anchor placement, palette harmony, and night readability.
6. Check the run log for `ArtLibrary`, missing-texture, or import errors.

Do not claim completion until the cleaned asset is visible in an actual Godot capture or the user explicitly accepts that visual verification is unavailable.

## Acceptance Gates

| Gate | Pass condition |
|---|---|
| Style | Candidate matches the approved anchors in palette, pixel density, outline, and perspective |
| Candidates | More than one option was compared; the chosen option is recorded |
| Transparency | No magenta background, corner sparkle, debris, or unintended halo |
| Pixel integrity | Whole pixels, no unintended anti-aliasing, consistent outline |
| Scale | Silhouette reads at native size and at the in-game size |
| Integration | Asset path, registry, anchor, and loader agree; no missing-texture errors |
| Regression | Project tests pass and the visual capture matches the intended game state |
| Provenance | Source, working, cleaned, and installed files are recorded with hashes |

## Stop Conditions

Stop and report instead of pushing through when:

- the target size, anchor, or destination cannot be determined
- the incoming folder is not the browser’s download destination
- the expected number of downloads is missing
- Aseprite is unavailable or is a trial build that cannot save
- the generated result remains off-model after one refinement batch
- integrating the asset would require an unrelated renderer refactor
- the user has not approved replacing existing project art

