---
name: flutter-keel
description: Keeps an existing Flutter app on the official Flutter architecture (view → view model/bloc → repository → service) without a rewrite. Use in any Flutter project when adding or changing screens, widgets, blocs, cubits, notifiers, view models, repositories, services, or models; when asked to audit or review architecture or technical debt; when refactoring structure; or when starting a new Flutter app. Reads ARCHITECTURE.md, follows the project's existing pattern, blocks new architecture violations, and keeps a ratchet baseline (.arch-baseline, scripts/arch-check.sh) so the debt count only goes down. Supports BLoC/Cubit, Riverpod, and Provider.
---

# flutter-keel

Keep the app's architecture steady while it changes. New code follows the rules. Old violations are recorded and may only go down. Nothing gets rewritten as a side effect.

Rules come from the official Flutter architecture guidance: https://docs.flutter.dev/app-architecture

## Step 0: Read the contract

1. If `ARCHITECTURE.md` exists at the project root, read it before writing code. Its stack, structure, decisions, and intentional exceptions override every default in this skill.
2. If it does not exist, run the light detection in `references/detection.md` (at most five commands). Do not run a full audit unless asked.
3. Work with what you found. The project's pattern wins over the examples in this skill.
4. Load the state management reference for the library new code uses. If `ARCHITECTURE.md` names one, load that one even when other libraries exist in the project. Otherwise match the project:
   - flutter_bloc → `references/state/bloc.md`
   - Riverpod → `references/state/riverpod.md`
   - Provider / ChangeNotifier → `references/state/provider.md`
   - GetX, more than one state library, another library, or none → `references/legacy.md`

## Step 1: Pick the mode

| Situation | Mode | Also load |
|---|---|---|
| Adding or changing code | Guardrail (default) | `references/principles.md` when a rule is unclear |
| "audit", "review the architecture", "how much debt" | Audit | `references/audit.md`, `references/principles.md` |
| "clean up", "refactor", fixing audit findings | Refactor | `references/refactor.md` |
| Empty `lib/` or a new app | Scaffold | `references/structure.md`, `references/templates/ARCHITECTURE.md` |

## Commands

Users can also run a mode directly: `/keel-audit` (audit), `/keel-check` (run and explain the ratchet), `/keel-fix [rule, file, or feature]` (refactor), `/keel-init` (scaffold). Each command loads this skill and follows the matching mode below. Guardrail mode has no command: it runs on every edit.

## Hard rules

These apply to every line you write. Full reasons and examples: `references/principles.md`.

- **FA01** Screens and widgets do not import repositories, data sources, API clients, or HTTP packages. They talk to their view model, bloc, or notifier.
- **FA02** Blocs, cubits, notifiers, and view models do not take `BuildContext`, navigate, or show dialogs. They emit state; the widget reacts.
- **FA03** Domain code does not import Flutter UI libraries, HTTP clients, services, or API models. Use cases may depend on repositories.
- **FA04** Repositories and services are created in the DI setup and passed in through constructors, never constructed where they are used. A service locator (`getIt<T>()`) is read only in the DI setup and where blocs or view models are created (`BlocProvider`, route builders), never inside blocs, repositories, or services.
- **FA05** Repositories do not import each other. Combine them in a view model or a use case.
- **FA08** New repositories get an interface (abstract class) unless `ARCHITECTURE.md` decides otherwise.

Default and conditional guidance (FA06 file size, FA07 API models, use cases, Result type, immutable state) is in `references/principles.md`. Use cases are optional: add one only when logic merges several repositories, is very complex, or is reused by several view models.

## Guardrail mode

1. Decide where each new file goes from `ARCHITECTURE.md` or the detected layout (`references/structure.md` has a placement table). If a rule needs a folder the project does not have yet (for example domain models), create it following `references/structure.md` and list it in the report as a decision to record in `ARCHITECTURE.md`.
2. Write the code following the hard rules and the state management reference.
3. Before you say the task is done, check every file you created or changed:
   - [ ] No repository, data source, local database, API client, `dio`, or `http` import in screens or widgets (the place that creates a bloc or view model, such as a route builder, may import and read repositories to pass them in)
   - [ ] No `BuildContext`, `Navigator`, `showDialog`, or `ScaffoldMessenger` in state classes
   - [ ] No Flutter UI, HTTP, service, or API model import in domain code
   - [ ] No `XRepository()` or `XService()` outside the DI setup
   - [ ] No repository importing another repository
   - [ ] No API or database model passed to a widget
4. If a file you touched already broke a rule before your change, that is existing debt. Do not add to it. Fix it only when the fix is small and inside the task's scope; otherwise leave it and mention it in one line.
5. If the user explicitly asks for something that breaks a rule, do it, say which rule it breaks, and offer to record it under Intentional exceptions in `ARCHITECTURE.md`.
6. Run `flutter analyze` on the files you touched. If it cannot run (for example dependencies cannot be fetched), say so in the report and that the code is not type-checked.
7. If `scripts/arch-check.sh` exists, run it. A failure means your change added a violation: fix it before finishing. If counts went down, tell the user to run `scripts/arch-check.sh --update`.

## Audit mode

Follow `references/audit.md`. Summary:

- Read-only on source code. Writes only `ARCHITECTURE.md` (from `references/templates/ARCHITECTURE.md`), `.arch-baseline`, and `scripts/arch-check.sh` (from `references/templates/arch-check.sh`).
- Tune the script's rule paths to the project, run it, and sample real files to confirm each finding before reporting it.
- Record team decisions as intentional exceptions, not violations.
- Report counts, examples, and a fix order. On a re-audit, compare with the previous baseline. Never raise a baseline number.

## Refactor mode

Follow `references/refactor.md`. One recipe at a time, one small change set, verify with `flutter analyze`, the existing tests, and `scripts/arch-check.sh`, then lock in lower counts with `scripts/arch-check.sh --update`. Stop and ask when a step would change behavior or a public API.

## Scaffold mode

For a new app:

1. Use the hybrid layout from `references/structure.md` unless the user asks for feature-first. If the user gave no preference, go ahead with hybrid and say so in the report.
2. Confirm the state management library and the DI mechanism. Add only those packages. Record other recommendations (go_router, equatable or freezed) under Decisions in `ARCHITECTURE.md`, to be added when first needed.
3. Create the folder skeleton from the tree in `references/structure.md`, with a `.gitkeep` in each empty folder, an empty DI setup file, and `main.dart` calling it.
4. Write `ARCHITECTURE.md` from `references/templates/ARCHITECTURE.md`. Write "None." under Intentional exceptions and Known debt.
5. Copy `references/templates/arch-check.sh` to `scripts/arch-check.sh`, run `chmod +x scripts/arch-check.sh`, then run `scripts/arch-check.sh --update` to start a zero baseline.
6. Stop at the skeleton. Build a sample feature only if the user asks. For detailed greenfield feature work, the official `flutter-apply-architecture-best-practices` skill covers it if installed; otherwise continue in guardrail mode.
7. In the report, list every decision you made by default so the user can review it.

## Finishing a task

End with a short report:
- What changed and where.
- Rules checked on the touched files, and any rule you broke on request.
- Existing debt you saw but did not fix, one line each.
- The `scripts/arch-check.sh` result, if the project has it.

## What this skill does not do

- Rewrite or move working code outside the task.
- Add packages to match an example.
- Recommend GetX for new code.
- Replace the project's documented decisions with its own defaults.
