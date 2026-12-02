# Contributing

Thanks for helping. flutter-keel is small on purpose: a short `SKILL.md`, references the agent loads only when needed, and one script. Changes should keep it that way.

## Run the checks

```bash
/bin/bash tests/arch-check.test.sh   # behavior of the ratchet script
/bin/bash tests/lint.sh              # manifests, versions, structure, language
```

Use `/bin/bash` on macOS so the script is tested under bash 3.2, the version most Macs ship. CI runs both suites on macOS and Linux.

## Rule IDs

- Never renumber or reuse a rule ID. Projects store IDs in `.arch-baseline` and `ARCHITECTURE.md`.
- New rules get the next free ID and a section in `references/principles.md` and `references/refactor.md`.
- A rule checked by the script needs a fixture in `tests/arch-check.test.sh` first: write the failing test, watch it fail, then change the pattern.
- Only add a rule to the script when a text match decides it with no judgment. A check that raises false alarms gets switched off by the teams that use it.

## Adding a state library

To support another state library:

1. Add `skills/flutter-keel/references/state/<name>.md` with the three sections every state file has: `## Mapping`, `## Rules in this library`, `## Common mistakes`.
2. Add a detection row in `references/detection.md`.
3. Add a line to Step 0 in `SKILL.md`.
4. Add a lint check for the new file in `tests/lint.sh`.

## Writing

- English only.
- Examples are generic (`UserRepository`, `ProfileScreen`, `CartBloc`). Do not paste code, names, or paths from private projects.
- Link each rule to the official page it comes from on docs.flutter.dev.
- Keep `SKILL.md` under 250 lines. Detail belongs in `references/`.

## Releases

Bump the version in `CHANGELOG.md` and in every manifest (`.claude-plugin/`, `.codex-plugin/`, `.cursor-plugin/`). `tests/lint.sh` fails if they disagree.
