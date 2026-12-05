# Ember & Fang Project Adapter

Read this after the general skill preflight when working in this repository.

## Preferred Local Workflow

Set Gemini downloads to:

```text
/Users/krishnupradhan/Developer/ember-and-fang/art/incoming
```

Start a batch:

```sh
SKILL="${SPRITECOOK_SKILL_DIR:-$HOME/.codex/skills/spritecook-pixel-pipeline}"
"$SKILL/scripts/run.sh" start tower_bramble:3 --gemini-skill ember-fang-sprite-forge --open
```

For the repository copy, set `SPRITECOOK_SKILL_DIR="$PWD/skills/spritecook-pixel-pipeline"` first.

Prompt files are written under `art/batches/<batch>/prompts.txt`. Download the candidates into `art/incoming/`, then ingest:

```sh
"$SKILL/scripts/run.sh" ingest --open
```

Candidates and contact sheets land under:

```text
art/candidates/<batch>/
```

After cleanup, stage or install:

```sh
"$SKILL/scripts/run.sh" finish --pick a --source art/candidates/<batch>/a/cleaned.png
"$SKILL/scripts/run.sh" finish --pick a --source art/candidates/<batch>/a/cleaned.png --install --test
```

`finish --install` backs up an existing destination under `art/backups/`.

## Project Facts

- Engine: Godot 4.7, GL Compatibility renderer.
- Render surface: 960x540, authored at native 2x; simulation space is 480x270.
- Sprites: `assets/sprites/<group>/` with editable `.aseprite` sources and exported PNG frames.
- Sprite registry and anchors: `scripts/autoload/art_library.gd`.
- Palette source: `scripts/autoload/palette.gd`.
- Procedural Aseprite generators: `tools/aseprite/*.lua`; rebuild them with `./tools/aseprite/build.sh`.
- Visual evidence and reference captures: `production/qa/evidence/`.
- Local generation intake and batch history: `art/`.

The project's visual language is a warm, ink-outlined pixel-art camp against a dark, cool forest. Sir Pip, the tent, Rowan, the tower families, and the spider family are the first style anchors. Inspect the current textures before choosing a reference; do not trust a stale dimension written in documentation.

## Asset Rules

- Treat registry sizes and anchors as render pixels, not simulation units.
- A record's `size` must equal the loaded texture size. An anchor is an integer distance from the texture's left and top edges and must stay within `[0, w] x [0, h]`.
- Existing filenames use sequence prefixes such as `idle_0.png`, `walk_3.png`, or `lv1_0.png`. Match the family's current convention.
- Do not use bilinear scaling or half-pixel placement.
- Keep the transparent canvas and anchor consistent when replacing art. A visually centered sprite with the wrong anchor will move in game.
- If the asset is backed by a Lua generator, update the generator and rebuild the export. If it is an imported candidate cleaned by hand, keep the `.aseprite` source and exported PNG together and do not route it through an unrelated generator.

## Integration Checks

After adding or replacing an asset:

1. Check the texture dimensions directly, for example with `sips -g pixelWidth -g pixelHeight <file>`.
2. Update `scripts/autoload/art_library.gd` if the size, anchor, role, or loader path changed.
3. Run the unit and integration suite:

   ```sh
   ./run.sh --headless res://tests/test_runner.tscn
   ```

4. Capture the relevant scene. Useful existing examples:

   ```sh
   ./run.sh -- --auto-start --day=3 --phase=night --capture=/tmp/n3.png --frames=40
   ./run.sh -- --auto-start --build=lantern --open-menu=pad --capture=/tmp/menu.png
   ./run.sh -- --auto-start --spawn=boss,splitter,spitter --phase=night --capture=/tmp/boss.png
   ```

5. Search the run log for `ArtLibrary`, missing textures, or import errors.
6. Inspect the capture at gameplay scale. Check that the new sprite reads against the camp, forest, and night lighting rather than only against a neutral checkerboard.

## Aseprite

The project expects Aseprite at:

```text
/Applications/Aseprite.app/Contents/MacOS/aseprite
```

or at the path in the `ASEPRITE` environment variable. Verify it exists before starting a batch. If it is missing, report the prerequisite rather than silently substituting a different editor.

The installed Aseprite build may be a trial. Trial builds cannot save. If Aseprite reports a trial restriction, stop before the cleanup handoff and ask for a licensed copy or another pixel editor.

