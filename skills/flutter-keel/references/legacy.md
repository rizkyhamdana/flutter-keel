# Legacy and mixed projects

flutter-keel keeps working code working. It never migrates a state library or a layout as a side effect of another task.

## GetX

Detected by `get:` in `pubspec.yaml`.

- When editing a GetX feature, follow the existing GetX pattern in that feature.
- Do not recommend or introduce GetX for new code. When the user asks for a new feature in a GetX project, check `ARCHITECTURE.md` for the target library; if it does not name one, ask once whether to follow GetX or use another library.
- The rules still apply, in GetX form:
  - A `GetxController` is the view model.
  - FA01: widgets talk to controllers, not to repositories.
  - FA02: `Get.to`, `Get.back`, `Get.dialog`, and `Get.snackbar` inside a controller are the GetX form of FA02. Record existing ones as known debt; do not add more. Prefer exposing state that the view reacts to.
  - FA04: `Get.put` and `Get.lazyPut` of repositories belong in bindings, which are the DI setup.

## Other state libraries, or none

When the project uses a library this skill does not name (for example Refena, MobX, signals) or no library at all (`StatefulWidget`, singletons, an event bus):

1. Load the closest reference: Riverpod-like provider libraries → `state/riverpod.md`; `ChangeNotifier`, `ValueNotifier`, or plain `State` classes → `state/provider.md`; event-driven blocs → `state/bloc.md`.
2. Decide which classes play the view model role and write that mapping under Stack in `ARCHITECTURE.md`, so the next agent does not have to work it out again.
3. Do not introduce a state library as a side effect of a task.

## No repository layer

Some apps have no repositories: services or notifiers hold data access, caching, and state together. Then:

- Treat the classes that own a data type (`XService`) as the repository role for FA05, FA06, and FA08, and the true data sources (HTTP clients, database classes, gateways) as services for FA01.
- Record "no repository layer" under Decisions, and whether new code should add one. Do not count the existing shape as debt unless the team decides it is.

## Mixed projects

Two state libraries, or two layouts, in one app.

- Inside the feature you are changing, that feature's pattern wins.
- New features follow `ARCHITECTURE.md`. If it is missing, ask once which pattern new features should use, and offer to record the answer.
- Do not mix two state libraries inside one feature.

## Preparing a later migration

When the team wants to move off a library, isolate first and migrate later:

1. Put a repository interface between the old code and its data source (FA08), so the data layer does not care which state library calls it.
2. Keep state classes thin: move logic into repositories or use cases that have no dependency on the state library.
3. Migrate one feature at a time. Each step must pass `scripts/arch-check.sh` and the existing tests.
