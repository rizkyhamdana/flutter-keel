<p align="center">
  <img src="./brand/banner.svg" alt="flutter-keel: keeps your Flutter app's architecture steady" width="100%">
</p>

<p align="center">
  <a href="https://github.com/rizkyhamdana/flutter-keel/actions/workflows/ci.yml"><img src="https://github.com/rizkyhamdana/flutter-keel/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/rizkyhamdana/flutter-keel/releases"><img src="https://img.shields.io/github/v/release/rizkyhamdana/flutter-keel?label=version&color=1E4FD8" alt="Version"></a>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-0B1A30" alt="License: MIT"></a>
</p>

**flutter-keel** is an AI agent skill for Flutter apps that are already in production. It keeps every change on the [official Flutter architecture](https://docs.flutter.dev/app-architecture), records the debt you already have, and fails the build if that debt grows. You never have to rewrite the app first.

A keel sits under a boat, out of sight, and keeps it upright in rough water. For an app, the rough water is deadlines, team changes, and AI-written code.

- **It follows your project.** The agent reads your `ARCHITECTURE.md`, or detects your stack and layout, and puts new code where your team would.
- **It stops new violations.** Each change the agent makes is checked against the rules before it says the task is done.
- **It shows the debt going down.** An audit counts today's violations, and a small bash script fails CI when a count rises.

Installs for Claude Code, Codex, Cursor, Gemini CLI, and other agents that read [Agent Skills](https://skills.sh). Supports BLoC/Cubit, Riverpod, and Provider.

## Quick start

In your Flutter project:

```bash
npx skills add rizkyhamdana/flutter-keel
```

Then run the audit:

```text
/keel-audit
```

Or just ask in your own words: "audit the architecture of this app". The agent writes three files to your project: `ARCHITECTURE.md` (your stack, decisions, and known debt), `.arch-baseline` (the counts), and `scripts/arch-check.sh` (the check). From then on, the skill runs by itself whenever the agent edits screens, blocs, repositories, or services.

## Commands

| Command | What it does |
|---|---|
| `/keel-audit` | Audits the app, writes the three files, and ranks what to fix first. Add `report-only` to skip writing files. |
| `/keel-check` | Runs `scripts/arch-check.sh` and explains each result: which file broke which rule, and how to fix it. Changes nothing. |
| `/keel-fix [rule, file, or feature]` | Pays down one piece of debt with a small, verified refactor, for example `/keel-fix FA01 cart`. With no argument, it proposes the top item from the last audit. |
| `/keel-init [bloc, riverpod, or provider]` | Sets up a new app: official layout, `ARCHITECTURE.md`, and a zero baseline. |

You never need a command for the guardrail: it runs on every edit. Plain requests work too; the commands are shortcuts to the same modes.

In Claude Code, the commands are `/keel-audit` and so on when installed with `npx skills add`, and `/flutter-keel:keel-audit` and so on when installed as a plugin. In other agents, if there is no slash menu for skills, ask for the command by name, for example "run keel-check".

## Tested on public apps

Audits of four open-source Flutter apps, each count confirmed by opening sample files. Commits, the files each audit wrote, and steps to reproduce are in [docs/proof](./docs/proof/README.md).

| App | Stack | UI reaching into data (FA01) | State classes navigating (FA02) | Built outside DI (FA04) | Files over 800 lines (FA06) |
|---|---|---|---|---|---|
| Compass (official Flutter sample) | Provider | 0 | 0 | 0 | 0 |
| LocalSend | Refena | 5 | 6 | 1 | 1 |
| Bagisto mobile | BLoC | 21 | 0 | 13 | 6 |
| Ente Photos | No state library | 66 | 0 | 7 | 10 |

The same feature request, given to two agents on Bagisto's cart screen, shows what the skill changes. The cart page already builds a repository inside its widget. The agent without the skill copied that pattern, and `arch-check.sh` failed (`FA01 21 -> 22`, naming the new widget). The agent with the skill injected the repository through a factory in the DI setup and passed. On a part of the app that was already clean, both agents wrote the same clean code. Details in [docs/proof](./docs/proof/README.md).

## What changes

Agents copy the code around them. Next to a screen that already calls the data layer, an agent without the skill can write this:

```dart
class ProfileScreen extends StatefulWidget { /* ... */ }

class _ProfileScreenState extends State<ProfileScreen> {
  final _orders = OrderRepository(); // FA04: built inside the widget
  List<Order> _items = [];

  @override
  void initState() {
    super.initState();
    _orders.fetchForUser().then((o) => setState(() => _items = o)); // FA01: UI calls the data layer
  }
}
```

With flutter-keel, the same request follows the project's pattern, here a Cubit with an injected repository:

```dart
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({required OrderRepository orders}) : _orders = orders, super(const ProfileState());
  final OrderRepository _orders;

  Future<void> load() async {
    emit(state.copyWith(status: Status.loading));
    final items = await _orders.fetchForUser();
    emit(state.copyWith(status: Status.ready, items: items));
  }
}
```

The agent then ends with a short report: what changed, which rules it checked on the files it touched, any old debt it saw but left alone, and the result of `scripts/arch-check.sh`.

## How it works

```text
audit ──► ARCHITECTURE.md + .arch-baseline ──► guardrail on every edit
  ▲                                                     │
  └──────── re-audit ◄──── scripts/arch-check.sh in CI ◄┘
```

| Mode | When | What the agent does |
|---|---|---|
| Guardrail | Every edit, automatically | Places files where the project expects them, follows the rules, checks the files it touched |
| Audit | `/keel-audit`, or "audit the architecture" | Counts violations, confirms them by reading samples, writes the three files, ranks what to fix first |
| Refactor | `/keel-fix FA01 cart`, or "fix the FA01 findings in the cart feature" | One small, verified step at a time, then locks in the lower count |
| Scaffold | `/keel-init`, or a new, empty app | Sets up the official layout, `ARCHITECTURE.md`, and a zero baseline |

Projects that already break the rules are the normal case. Existing violations are recorded as known debt. The agent does not add to them, and fixes them only when the fix is small and inside the task.

## Rules

Each rule comes from the [Flutter team's recommendations](https://docs.flutter.dev/app-architecture/recommendations). Reasons and examples are in [principles.md](./skills/flutter-keel/references/principles.md).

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

## The ratchet script

`scripts/arch-check.sh` is plain bash, tested on macOS bash 3.2 and Linux, with no dependencies. It works without any AI agent, so the whole team is covered.

```bash
scripts/arch-check.sh            # compare with .arch-baseline
scripts/arch-check.sh --update   # record lower counts (refused if any count went up)
```

Exit codes: `0` passed, `1` a count went up, `2` setup or usage error.

Example output when a change adds a violation:

```text
FA01  42 -> 43  UP +1  UI imports a repository, data source, local database, API client, or HTTP client
    new: lib/feature/cart/cart_page.dart
FA02  0  ok  State class uses BuildContext, navigation, or dialogs
FA04  17  ok  Repository or service constructed outside the DI setup
arch-check: FAILED. New architecture violations above. See ARCHITECTURE.md for how to fix them.
```

The count is files: a widget that builds three repositories counts once. Next to each file, `.arch-baseline` also records how many of its lines break the rule, so a file that is already listed cannot quietly get worse:

```text
FA01  42  DEEPER in 1 file(s)  UI imports a repository, data source, local database, API client, or HTTP client
    deeper: lib/feature/cart/cart_page.dart 2 -> 3
```

That fails like a rise in the count. A file's number is matching lines, not violations: two on one line count once. If a reformat splits one matching line into two, raise that file's number in `.arch-baseline` by hand.

`--update` never raises a number. Raising one means editing `.arch-baseline` by hand or deleting and re-creating it, and either shows up in the diff. When a change fixes one file and breaks another, or renames a file, the count stays the same and the check passes, but the newly breaking file is listed with a warning so a reviewer still sees it.

Run it in CI:

```yaml
- name: Architecture ratchet
  run: scripts/arch-check.sh
```

Or as a pre-commit hook (`.git/hooks/pre-commit`):

```bash
#!/bin/sh
scripts/arch-check.sh || exit 1
```

Keep the baseline's line endings stable across Windows and macOS with a `.gitattributes` line: `.arch-baseline text eol=lf`.

## Install

**skills.sh** (any Agent Skills client):

```bash
npx skills add rizkyhamdana/flutter-keel
```

This installs the skill into `.agents/skills/flutter-keel/`, which Codex, Cursor, Gemini CLI and other clients read, and links it into `.claude/skills/` for Claude Code. Choose agents with `-a` (for example `-a claude-code -a cursor`), or add `-g` to install for your user instead of one project.

**Claude Code plugin:**

```text
/plugin marketplace add rizkyhamdana/flutter-keel
/plugin install flutter-keel@flutter-keel
```

**Codex and Cursor plugin marketplaces:** the repo also ships `.codex-plugin/`, `.agents/plugins/`, and `.cursor-plugin/` manifests. The `npx skills add` route is the one the maintainer tests; the marketplace manifests have not been tested in those tools yet, and reports are welcome.

**Manual:** copy `skills/flutter-keel/` into your agent's skills folder (for example `.agents/skills/` or `.claude/skills/`) and keep `references/templates/arch-check.sh` executable.

## With the official Flutter skill

The Flutter team publishes [`flutter-apply-architecture-best-practices`](https://github.com/flutter/agent-plugins), which shows how to structure a new app and build a feature the recommended way. flutter-keel covers what comes after: keeping an existing app on that architecture, measuring how far it is from it, and closing the gap without a rewrite. Install both.

## Supported

- State management: BLoC/Cubit, Riverpod, Provider/ChangeNotifier.
- GetX: existing GetX code is followed, never recommended for new code.
- Layouts: the official hybrid layout and feature-first, including projects that mix both.

## Stability

From 1.0.0, these are the public contract and follow [semantic versioning](https://semver.org/). Changing any of them is a major release:

- Rule IDs FA01 to FA08 and what each one means.
- The `.arch-baseline` format: `ID=count` lines and `ID:path` lines, which may end in `=count` (from 1.3.0; lines without it are still read).
- The `arch-check.sh` command line: no argument, `--update`, and exit codes `0`, `1`, `2`.
- The section headings of `ARCHITECTURE.md`.

New rules get new IDs in a minor release, and pattern fixes ship in minor or patch releases. Each project keeps its own copy of `scripts/arch-check.sh`, so updating the skill never changes a project's check by itself. When you copy a newer template into a project, a pattern that now finds more files shows as a rise: review those files, then run `--update` once.

## Contributing

See [CONTRIBUTING.md](./CONTRIBUTING.md). Logo files, colours, and usage rules are in [brand/](./brand/README.md).

## License

MIT. See [LICENSE](./LICENSE).
