# flutter-keel

> flutter-keel keeps your Flutter app's architecture steady. An AI agent skill that holds existing apps to the official Flutter architecture, so the debt only goes down and never up, without a rewrite.

A keel is the beam along the bottom of a ship that keeps it upright and on course in rough water. Deadlines, team changes, and AI-written code are the rough water. flutter-keel is the part that keeps the app's architecture from drifting.

## Why

AI coding agents write code that works and quietly erodes structure: a screen that calls a repository directly, a cubit that navigates, a repository built with `new` in the middle of a widget. Most architecture skills assume a clean new app. Production apps are not clean, and nobody rewrites them.

flutter-keel is for the app you already ship:

- **It follows your pattern.** It reads your `ARCHITECTURE.md`, or detects your stack and layout, and puts new code where your team would.
- **It blocks new violations.** Every change the agent makes is checked against the rules before the agent calls it done.
- **It measures debt going down.** An audit records how many violations exist today. A small script fails the build if that number ever goes up.

## How it works

```
audit ──► ARCHITECTURE.md + .arch-baseline ──► guardrail on every edit
  ▲                                                     │
  └──────── re-audit ◄──── scripts/arch-check.sh in CI ◄┘
```

1. **Audit** (on request): the agent measures the app and writes `ARCHITECTURE.md` (your decisions and known debt), `.arch-baseline` (the counts), and `scripts/arch-check.sh` (the check).
2. **Guardrail** (every edit): new code follows the rules. Old violations in a file the agent touches are left alone or fixed if small, never added to.
3. **Ratchet** (every commit or CI run): `scripts/arch-check.sh` fails when any count rises above the baseline. Counts can only go down.
4. **Refactor** (on request): the agent pays down one rule at a time with small, verified steps.

## Rules

Based on the [official Flutter architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations). Details and examples: [principles.md](./skills/flutter-keel/references/principles.md).

| ID | Rule | Checked by |
|---|---|---|
| FA01 | Screens and widgets do not import repositories, data sources, local databases, API clients, or HTTP packages | script |
| FA02 | Blocs, cubits, notifiers, and view models do not use `BuildContext`, navigation, or dialogs | script |
| FA03 | Domain code does not import Flutter UI, HTTP clients, services, or API models | script |
| FA04 | Repositories and services are created in the DI setup, not where they are used | script |
| FA05 | Repositories do not import each other | script |
| FA06 | Repository and state files stay under 800 lines | script |
| FA07 | API and database models stay in the data layer | audit |
| FA08 | Repositories have an interface | audit |

## Install

With [skills.sh](https://skills.sh), for any agent that supports Agent Skills. Run it in your Flutter project:

```bash
npx skills add rizkyhamdana/flutter-keel
```

It installs the skill into `.agents/skills/flutter-keel/`, which Codex, Cursor, Gemini CLI and other Agent Skills clients read, and links it into `.claude/skills/` for Claude Code. Pick agents explicitly with `-a`, for example `-a claude-code -a cursor`. Add `-g` to install for your user instead of one project.

Claude Code, as a plugin:

```
/plugin marketplace add rizkyhamdana/flutter-keel
/plugin install flutter-keel@flutter-keel
```

Codex and Cursor plugin marketplaces: the repo also ships `.codex-plugin/`, `.agents/plugins/` and `.cursor-plugin/` manifests for adding it from the repo URL. The `npx skills add` route above is the one the maintainer tests; the marketplace manifests follow the same layout as other published skills but have not been tested in those tools yet. Reports are welcome.

Manual: copy `skills/flutter-keel/` into your agent's skills folder, for example `.agents/skills/` or `.claude/skills/` in your project, and keep `references/templates/arch-check.sh` executable.

## Use

The skill activates on its own when the agent works in a Flutter project. Some prompts:

- "Audit the architecture of this app." Runs the audit and writes the three files.
- "Add a profile screen." Guardrail mode runs automatically; the agent reports what it checked.
- "Fix the FA01 findings in the cart feature." Refactor mode, one safe step at a time.

## The ratchet script

`scripts/arch-check.sh` is plain bash (macOS bash 3.2 and Linux), with no dependencies. It works without any AI agent.

```bash
scripts/arch-check.sh            # compare with .arch-baseline
scripts/arch-check.sh --update   # record lower counts (refused if any count went up)
```

Exit codes: `0` passed, `1` a count went up, `2` setup or usage error.

Sample output when a change adds a violation:

```
FA01  42 -> 43  UP +1  UI imports a repository, data source, local database, API client, or HTTP client
    new: lib/feature/cart/cart_page.dart
FA02  0  ok  State class uses BuildContext, navigation, or dialogs
FA04  17  ok  Repository or service constructed outside the DI setup
arch-check: FAILED. New architecture violations above. See ARCHITECTURE.md for how to fix them.
```

`--update` never raises a number. Raising one means editing `.arch-baseline` by hand or deleting and re-creating it, and either shows up in the diff for review. When a change fixes one file and breaks another, the count stays the same and the check passes, but the newly breaking file is listed with a warning so a reviewer still sees it.

Keep the baseline's line endings stable across Windows and macOS checkouts with a `.gitattributes` line:

```
.arch-baseline text eol=lf
```

GitHub Actions:

```yaml
- name: Architecture ratchet
  run: scripts/arch-check.sh
```

Pre-commit hook (`.git/hooks/pre-commit`):

```bash
#!/bin/sh
scripts/arch-check.sh || exit 1
```

## How it relates to the official Flutter skill

The Flutter team publishes [`flutter-apply-architecture-best-practices`](https://github.com/flutter/agent-plugins), which shows how to structure a new app and build a feature the recommended way. flutter-keel covers what comes after: keeping an existing app on that architecture, measuring how far it is from it, and closing the gap without a rewrite. They work well installed together.

## Supported

- State management: BLoC/Cubit, Riverpod, Provider/ChangeNotifier.
- GetX: existing GetX code is followed, never recommended for new code.
- Layouts: the official hybrid layout and feature-first, including mixed projects.

## Stability

From 1.0.0, these are the public contract and follow [semantic versioning](https://semver.org/). Changing any of them is a major release:

- Rule IDs FA01–FA08 and what each one means.
- The `.arch-baseline` format: `ID=count` lines and `ID:path` lines.
- The `arch-check.sh` command line: no argument, `--update`, and exit codes `0`, `1`, `2`.
- The section headings of `ARCHITECTURE.md`.

New rules get new IDs in a minor release, and pattern fixes ship in minor or patch releases. Each project keeps its own copy of `scripts/arch-check.sh`, so updating the skill never changes a project's check by itself. When you copy a newer template into a project, a pattern that now finds more files shows as a rise: review those files, then run `--update` once.

## Contributing

See [CONTRIBUTING.md](./CONTRIBUTING.md).

## License

MIT. See [LICENSE](./LICENSE).
