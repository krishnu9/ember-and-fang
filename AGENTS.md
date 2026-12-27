# Pip and the Long Night Agent Notes

The project’s full orchestration and collaboration contract lives in
`CLAUDE.md`. This file adds only project-local routing that Codex agents should
not miss.

## Pixel Art

- Use `skills/spritecook-pixel-pipeline/` for sprite candidates, batch intake,
  Aseprite cleanup, and Godot integration.
- Keep generated candidates and staged assets under `art/`; the default browser
  download folder is `art/incoming/`.
- Read `skills/spritecook-pixel-pipeline/SKILL.md` and
  `skills/spritecook-pixel-pipeline/references/ember-and-fang.md` before running
  the pipeline.
- `finish --install` creates backups under `art/backups/`; inspect before
  replacing shipped art.
- Aseprite’s trial build cannot save. Do not claim the pipeline is complete
  without a licensed editor and an in-game Godot capture.

