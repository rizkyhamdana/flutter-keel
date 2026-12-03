# Architecture

This file is the architecture contract for this app. AI agents read it before changing code; people read it before review. Decisions here override generic advice. Counts live in `.arch-baseline`; run `scripts/arch-check.sh` to compare.

## Stack

- State management: no state library. Screens are `StatefulWidget`s that call singleton services and listen to the global event bus (`Bus.instance`, `lib/core/event_bus.dart`, events in `lib/events/`). Shared screen state uses `InheritedWidget`s (`lib/states/`, `lib/ui/viewer/gallery/state/`). A few `ChangeNotifier` controllers exist (`*_controller.dart`, `lib/models/selected_*.dart`).
- Dependency injection: hand-written singletons. `main.dart` initializes `NetworkClient` (`lib/core/network/network.dart`) and `ServiceLocator` (`lib/service_locator.dart`), which exposes lazily built services through top-level getters (`collectionsService`, `entityService`, ...). Older services are `XService.instance` singletons.
- Navigation: `Navigator` (imperative routes).
- Models: hand-written classes in `lib/models/`, some freezed; API request/response models in `lib/gateways/<area>/models/`.

## Structure

- Layout: layered by type (closest to hybrid): `ui/` by feature, data split into `services/`, `gateways/`, `db/`.
- Screens: `lib/ui/<feature>/**/*_page.dart`, `*_screen.dart`, plus widgets in the same folders.
- State classes: the `State` of each `StatefulWidget`; shared state in `lib/states/` and `lib/ui/viewer/gallery/state/`; `ChangeNotifier` controllers as `*_controller.dart`.
- Repositories: none by name. `lib/services/` plays the repository role (source of truth, caching, sync) and also holds platform services.
- Services and API clients: API gateways in `lib/gateways/<area>/<area>_gateway.dart`; local databases in `lib/db/` (`XDB.instance`); HTTP via `NetworkClient` (`dio`).
- Domain models: no separate domain layer. `lib/models/` is shared by the database, services, and UI.

## Decisions

- Use cases: not used; screens call services directly.
- UI calls services directly: this is the current pattern (about 213 of 648 UI files import `lib/services/`). It is not counted by FA01. Not decided whether new screens should add a `ChangeNotifier` view model between the screen and services; to be confirmed by the team.
- Errors: exceptions, caught in services or screens. Not decided on a Result type.
- Repository interfaces: Not decided. Gateways are concrete classes (0 of 15 have an interface).
- New code: follow the surrounding feature. Do not add a state library (bloc, riverpod, provider) as a side effect of a task.

## Intentional exceptions

- `XService.instance`, `XDB.instance`, and the getters in `lib/service_locator.dart`: singleton lookups, not new objects. FA04 does not count them. Team to confirm.
- Singleton self-instances (`static final instance = X(...)`, `_instance ??= X(...)`, `_instance = X(...)`): excluded from the FA04 pattern.
- `lib/core/network/network.dart`: builds the `Dio` clients once at startup; part of the composition root, excluded from FA04.
- `lib/services/memories/memory_music_service.dart`: its `factory X.remote() => X(...)` builds its own singleton; excluded from FA04.
- `lib/ui/viewer/gallery/scrollbar/`: a widget file named `*_notifier.dart`, not a state class; excluded from FA02.
- `lib/states/` and `lib/ui/viewer/gallery/state/` are `InheritedWidget` holders; they are UI (checked by FA01) and use `BuildContext` by design.

## Known debt

- FA01 UI imports the data layer (66 files): screens and widgets call `FilesDB.instance`, other `lib/db/` classes, gateways, or `dio` directly. When touching one, move the call into the matching service (for example `CollectionsService`, `FilesService`) and call that instead. Do not add new `lib/db/` or gateway imports to UI.
- FA04 Constructed outside DI (7 files): `CastGateway(...)`, `SearchQueryService(...)`, `WallpaperClient()`, `StorageBonusGateway(...)` built where used. When touching one, build it in `lib/service_locator.dart` and pass it in.
- FA06 Large services (10 files over 800 lines, `collections_service.dart` 2774): do not add more to these; put new behaviour in a new, focused service.
- FA07 Data model in widgets (about 13 UI files import `lib/gateways/*/models/`): when touching, map the API model in the service and give the widget an app model.
- Services that import UI or use `BuildContext` (19 service/db/model files import `lib/ui/`, for example `search_service.dart`): do not add more; return data and let the screen navigate.
