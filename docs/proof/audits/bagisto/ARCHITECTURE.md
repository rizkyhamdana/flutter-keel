# Architecture

This file is the architecture contract for this app. AI agents read it before changing code; people read it before review. Decisions here override generic advice. Counts live in `.arch-baseline`; run `scripts/arch-check.sh` to compare.

## Stack

- State management: flutter_bloc (Bloc and Cubit). `provider` is in `pubspec.yaml` but no file imports it directly; it is only used through flutter_bloc's re-exports.
- Dependency injection: constructor injection through flutter_bloc's `MultiRepositoryProvider` / `MultiBlocProvider`, registered in `lib/main.dart` (the `GraphQLProvider` → `MultiRepositoryProvider` → `MultiBlocProvider` block). No get_it.
- Navigation: Navigator 1.0 (`Navigator.push` with `MaterialPageRoute`), plus the `AppNavigator` InheritedWidget in `lib/core/navigation/app_navigator.dart` for tab switching.
- Models: hand-written classes with `Equatable` and `fromJson` factories.
- API: GraphQL (`graphql_flutter`), clients built by `GraphQLClientProvider` in `lib/core/graphql/graphql_client.dart`; query strings in `lib/core/graphql/*_queries.dart`.

## Structure

- Layout: feature-first.
- Screens: `lib/features/<feature>/presentation/pages/<name>_page.dart` (bottom sheets also live in `pages/` as `<name>_bottom_sheet.dart`)
- Feature widgets: `lib/features/<feature>/presentation/widgets/`; shared widgets: `lib/core/widgets/`
- State classes: `lib/features/<feature>/presentation/bloc/<name>_bloc.dart` or `<name>_cubit.dart` (events, states, and the bloc in one file). App-wide cubits live next to their concern in `lib/core/<concern>/` (theme, locale, currency, channel, store_config, wishlist).
- Repositories: `lib/features/<feature>/data/repository/<name>_repository.dart` (concrete classes, no interfaces). Shared: `lib/core/store_config/store_config_repository.dart`.
- Services and API clients: `lib/core/graphql/graphql_client.dart`, `lib/core/notifications/`, `lib/core/channel/channel_bootstrap_service.dart`, `lib/core/recently_viewed/`, `lib/features/search/data/services/`, `lib/features/auth/domain/services/auth_storage.dart`.
- API models: `lib/features/<feature>/data/models/`
- Domain models: almost none. One exists at `lib/features/product/domain/models/`. Widgets render the API models from `data/models/` directly.

## Decisions

- Use cases: not used; blocs and cubits call repositories directly.
- Errors: exceptions mapped in the repository (`AccountException`, `AuthException`, `lib/core/error/error_mapper.dart`); blocs turn them into failure states.
- Repository interfaces: Not decided. No repository has one today. flutter-keel's default for new repositories is an abstract interface (FA08); confirm or override here.
- Composition: a page that creates its own bloc reads the repository from context (`context.read<XRepository>()` / `RepositoryProvider.of`) and passes it to `BlocProvider(create: ...)` or `RepositoryProvider.value` in a route builder. This is allowed and is how new screens should be wired. A new repository is registered in `MultiRepositoryProvider` in `lib/main.dart`.
- Static GraphQL client factory: `GraphQLClientProvider.buildClient()` / `.client` / `.authenticatedClient()` is documented in code as the way to obtain a client. Not decided whether it may be called outside `lib/main.dart`; new code should call it only in `lib/main.dart` and pass the client to repositories.

## Intentional exceptions

- `FCMService()` and `FirebaseService()` (`lib/core/notifications/`): factory singletons; `FCMService()` is a lookup, not a new object. Used in `lib/main.dart` and `lib/features/account/presentation/bloc/settings_cubit.dart`. Not counted by FA04. To be confirmed by the team; new code should receive an injected instance.
- App-wide cubits in `lib/core/` (`ThemeCubit`, `LocaleCubit`, `CurrencyCubit`, `ChannelLogoCubit`, `StoreConfigCubit`, `WishlistCubit`) and the app-wide blocs `AuthBloc`, `CartBloc`, `CategoryBloc`, `HomeBloc` created in `lib/main.dart`: shared by many screens on purpose.
- Pages that import a repository only to read it from context and hand it to a `BlocProvider` or `RepositoryProvider.value` in a route builder (for example `orders_page.dart`, `account_menu_page.dart`, `category_products_grid_page.dart`): composition, not FA01.

## Known debt

Counts are in `.arch-baseline`. Do not add more; fix them when you touch the file and the fix fits the task.

- FA01 UI calls the data layer (21 files): widgets call repository methods, build GraphQL clients, read `AuthStorage`/`SharedPreferences`, or use `Dio`/`http` directly. When touching one, move the call into the screen's bloc or cubit (add an event or method) and let the widget react to state.
- FA03 Domain imports local storage (1 file): `auth_storage.dart` is a SharedPreferences service sitting in `domain/services/`. Move it to `lib/features/auth/data/services/` in a dedicated refactor and inject it.
- FA04 Constructed outside DI (13 files): `AccountRepository(...)`, `CheckoutRepository(...)`, `NewsletterRepository(...)`, `ImageSearchRepository(...)` and services are built inside widgets and `WishlistCubit`. When touching one, read the instance from context (register it in `lib/main.dart` if missing) and pass it through the constructor.
- FA06 Large repository or state file (6 files): `account_repository.dart` (2033 lines), `checkout_bloc.dart` (2007), `cart_bloc.dart` (1125), `checkout_repository.dart` (978) and two more. Do not grow them; put new data types in a new repository and new flows in a new bloc.
- FA07 API models in widgets (about 62 UI files): widgets render `data/models/` classes directly. New screens may keep doing so until the team decides on domain models; do not pass raw `Map` JSON to widgets.
- FA08 Repositories without interface (0 of 9 have one): add an abstract interface when a repository is created or when a test needs a fake.
