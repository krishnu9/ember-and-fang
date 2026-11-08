# Studio skills

Process/workflow skills ported from
[Donchitos/Claude-Code-Game-Studios](https://github.com/Donchitos/Claude-Code-Game-Studios)
(MIT). Implementation skills (Godot, tower defense, UI, audio, shaders) are not
duplicated here — they come from the globally installed skill set.

## What was changed for OpenCode

- Frontmatter reduced to `name`, `description`, `license`, `metadata`.
  Claude Code fields (`allowed-tools`, `model`, `user-invocable`, `argument-hint`)
  were removed.
- Shell pre-execution (`` !`...` ``) removed. Skills read `project.yaml`
  directly instead of running the upstream config resolver.
- `AskUserQuestion` → the `question` tool. `Agent` → `subagent`.
- Upstream bash helpers under `.claude/scripts/` were replaced with plain
  instructions; the vendored `references/` files are self-contained.
- `.claude/` paths rewritten to skill-local `references/`.

## Use

Skills are model-invoked, not slash commands. Reference one with `@skill-id` or
ask for it by name, e.g. `@balance-check`, `@code-review scripts/core`,
`@reverse-document design scripts/core`.

Config lives in `project.yaml` at the repo root. Personal overrides go in
`project.local.yaml` (gitignored).

## Re-syncing upstream

Re-run the conversion rather than copying files by hand: the upstream skills
depend on Claude Code's runtime and will not work if dropped in verbatim.

## License

The upstream skills are MIT, copyright (c) 2026 Donchitos. The full text is in
`LICENSE-CCGS.md` next to this file. The ported changes are under the same terms.

## Caveat

The upstream hooks and helper scripts enforced gates and wrote receipts
automatically. Here those are checklists the agent follows. Same process,
no enforcement.
