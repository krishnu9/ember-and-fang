# Technical Debt Register

Last updated: 2026-11-11
Total items: 4 | Estimated total effort: S

| ID | Category | Description | Files | Effort | Impact | Priority | Status | Added | Sprint |
|----|----------|-------------|-------|--------|--------|----------|--------|-------|--------|
| TD-001 | Architecture | `anchor_of()` returns `Vector2i.ZERO` for a missing record. ADR-0002 requires no default, `push_error` and skip. TR-world-renderer-016 (world-renderer story 004) replaces it — from `production/epics/sprite-library/story-001-sprite-record-and-anchor-table.md` | `scripts/autoload/art_library.gd` | S | High | — | Open | 2026-11-11 | Backlog |
| TD-002 | Code Quality | `_texture_for()` and `_build_tower_anchors()` dispatch on id prefixes (`begins_with("tower_")`). ADR-0002 says role is a stored field, never inferred from an id prefix — from `production/epics/sprite-library/story-001-sprite-record-and-anchor-table.md` | `scripts/autoload/art_library.gd` | S | Med | — | Open | 2026-11-11 | Backlog |
| TD-003 | Code Quality | `ArtLibrary.RENDER_SCALE` duplicates `WorldLayout.RENDER_SCALE`. The two constants can drift — from `production/epics/sprite-library/story-001-sprite-record-and-anchor-table.md` | `scripts/autoload/art_library.gd` | S | Low | — | Open | 2026-11-11 | Backlog |
| TD-004 | Code Quality | `_texture_for()` sends an unknown id to `spider()`. When the first `PROP` row lands, validation reports a size mismatch instead of "no texture loaded" — from `production/epics/sprite-library/story-001-sprite-record-and-anchor-table.md` | `scripts/autoload/art_library.gd` | S | Med | — | Open | 2026-11-11 | Backlog |
