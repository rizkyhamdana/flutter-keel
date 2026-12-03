# Architecture

This file is the architecture contract for this app. AI agents read it before changing code; people read it before review. Decisions here override generic advice. Counts live in `.arch-baseline`; run `scripts/arch-check.sh` to compare.

## Stack

- State management: provider (`ChangeNotifier` view models, read through `ListenableBuilder`)
- Dependency injection: provider, registered in `lib/config/dependencies.dart` (`providersRemote` for staging, `providersLocal` for development), installed by `MultiProvider` in `lib/main_development.dart` and `lib/main_staging.dart`. View models are built in `lib/routing/router.dart` route builders with `context.read()`.
- Navigation: go_router (`lib/routing/router.dart`, paths in `lib/routing/routes.dart`)
- Models: freezed + json_serializable

## Structure

- Layout: hybrid (official)
- Screens: `lib/ui/<feature>/widgets/<feature>_screen.dart`
- State classes: `lib/ui/<feature>/view_models/<feature>_viewmodel.dart`
- Repositories: `lib/data/repositories/<name>/<name>_repository.dart` (abstract) with `<name>_repository_<remote|local|dev|memory>.dart` implementations
- Services and API clients: `lib/data/services/` (`api/api_client.dart`, `api/auth_api_client.dart`, `local/local_data_service.dart`, `shared_preferences_service.dart`); API models in `lib/data/services/api/model/`
- Domain models: `lib/domain/models/`; use cases in `lib/domain/use_cases/`
- Shared widgets and themes: `lib/ui/core/ui/`, `lib/ui/core/themes/`

## Decisions

- Use cases: used when logic merges several repositories or wraps a platform action (`BookingCreateUseCase`, `BookingShareUseCase`); otherwise view models call repositories directly.
- Errors: `Result<T>` from `lib/utils/result.dart`, returned by services, repositories, and use cases. User actions are exposed as `Command0`/`Command1` from `lib/utils/command.dart`.
- Repository interfaces: abstract class for every repository; implementations are chosen per environment in `lib/config/dependencies.dart`.
- File size limit (FA06): 800 lines (default; not decided by the team).

## Intentional exceptions

Patterns that look like violations but are team decisions. Agents must not "fix" these. Write "None." if there are none.

- `lib/ui/home/widgets/home_screen_container.dart`: composition widget. It builds `HomeViewModel` from `context.read<BookingRepository>()` and `context.read<UserRepository>()` once in `initState`, the same job a route builder does. Excluded from FA01.
- `lib/routing/router.dart`: composition root for view models; reads `AuthRepository` for the auth redirect and `refreshListenable`. Excluded from FA04.

## Known debt

Existing violations. Do not add more; fix them when you touch the file and the fix fits the task. Write "None." when every count in `.arch-baseline` is zero.

- FA03 Domain imports Flutter UI: `lib/domain/use_cases/booking/booking_share_use_case.dart` imports `package:material_ui` and `lib/ui/core/ui/date_format_start_end.dart` to format the share text with `DateTimeRange`. When touching it, move the date-range formatting into a UI-free helper (for example `lib/utils/`) that takes two `DateTime`s, and have both the use case and the widget call it.
