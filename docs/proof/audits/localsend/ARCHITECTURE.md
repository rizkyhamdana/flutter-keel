# Architecture

This file is the architecture contract for this app. AI agents read it before changing code; people read it before review. Decisions here override generic advice. Counts live in `.arch-baseline`; run `scripts/arch-check.sh` to compare.

The repository-wide guidance in `../AGENTS.md` (isolates, Rust networking, FOSS markers, i18n) still applies; this file covers the Flutter app's layering only.

## Stack

- State management: Refena (`refena_flutter`), not Riverpod. `NotifierProvider` / `PureNotifier` for plain state, `ReduxProvider` + dispatched action classes for anything the isolate layer touches, `ViewProvider` for derived page view models.
- Dependency injection: Refena providers. Each provider is declared next to its class in `lib/provider/**` and receives its dependencies with `ref.read(...)` in the provider body. Bootstrap and overrides in `lib/config/init.dart` (`preInit` builds the `RefenaContainer`), mounted in `lib/main.dart`.
- Navigation: Routerino (`Routerino.context`, `context.push`) plus Refena's `NavigateAction` / `navigationProvider`. `init.dart` marks Routerino "TODO: Remove".
- Models: `dart_mappable` (`.mapper.dart`); freezed for FRB-adjacent unions in `localsend_isolates`.

## Structure

- Layout: flat, layered by type (no feature folders, no `data/` or `domain/` folders).
- Screens: `lib/pages/**/*_page.dart`, `lib/pages/tabs/*_tab.dart`
- Shared widgets and dialogs: `lib/widget/**`
- State classes: Refena notifiers in `lib/provider/**`; page view models in `lib/pages/**/*_vm.dart` and `lib/pages/**/*_controller.dart`
- Repositories: none. Refena notifiers named `XService` in `lib/provider/` hold state and talk to services directly; they are view model and repository in one.
- Services and API clients: `PersistenceService` (`lib/provider/persistence_provider.dart`, wraps shared_preferences), `HttpClientCollection` (`lib/provider/http_provider.dart`), and the isolate/Rust networking layer in `package:localsend_isolates` (`parentIsolateProvider`, `rust/api/*`).
- Domain models: no separate layer. `lib/model/**` and `package:localsend_isolates/model/*` (`Device`, `FileType`, ...) are used app-wide; `lib/model/persistence/*` doubles as storage and app models.

## Decisions

- Use cases: not used; notifiers call services directly and combine each other through `ref`.
- Errors: Not decided (exceptions caught in notifiers and widgets; no Result type).
- Repository interfaces: Not decided (no repository layer; services are concrete classes).
- Widgets talk to Refena notifiers and page view models only, never to `persistenceProvider`, `httpProvider`, `parentIsolateProvider`, or `localsend_isolates/rust/api` networking calls (to be confirmed by the team).

## Intentional exceptions

Patterns that look like violations but are team decisions. Agents must not "fix" these. Write "None." if there are none.

- Provider bodies in `lib/provider/**` that construct their notifier or service (`return FavoritesService(ref.read(persistenceProvider))`): this is Refena's DI, not FA04. The check ignores `return X(...)` and `=> X(...)` for this reason.
- `lib/config/init.dart`, `lib/main.dart`: composition root; may construct services and read any provider.
- `ServerService` constructing `ReceiveController` / `SendController` (`lib/provider/network/server/server_provider.dart`): internal event handlers of the server service, not separate services (to be confirmed by the team).
- Page view models in `lib/pages/**/*_vm.dart` / `*_controller.dart` may read service providers such as `parentIsolateProvider`; they are the view model layer.

## Known debt

Existing violations. Do not add more; fix them when you touch the file and the fix fits the task.

- FA01 UI imports a data service: move the call (`httpProvider.register`, `parentIsolateProvider` dispatch, `persistenceProvider.clear`) into a notifier method or redux action and call that from the widget.
- FA02 State class uses BuildContext or navigation: do not add new `Routerino.context`, `showDialog`, or `BuildContext` parameters in notifiers or view models. When touching one, expose a state change or result and let the page navigate or show the dialog.
- FA04 Service constructed outside DI: `SettingsService.setSaveWindowPlacement` builds `WindowDimensionsController` itself; read `windowDimensionProvider` instead.
- FA06 State file over 800 lines: `lib/provider/network/send_provider.dart`; when adding to it, put new logic in a separate action or helper file instead of growing it.
- FA07 Data models in widgets: about 5 UI files use wire DTOs or Rust FFI types (`model/dto/*`, `rust/api/model.dart`); map them in the notifier when touching the file.
