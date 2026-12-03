# Principles

The rules in this skill come from the official Flutter architecture guidance. The Flutter team calls its own list "recommendations, not strict rules" and labels each one Strongly recommend, Recommend, or Conditional. flutter-keel maps those labels to three tiers:

- **Hard** (Strongly recommend): new code always follows it.
- **Default** (Recommend): new code follows it unless the project decided otherwise.
- **Conditional**: follow what the project already does; apply it when the condition holds.

A project's `ARCHITECTURE.md` overrides any tier. Sources: [architecture guide](https://docs.flutter.dev/app-architecture/guide) and [recommendations](https://docs.flutter.dev/app-architecture/recommendations).

## The layers

```
View  →  View model  →  (Use case)  →  Repository  →  Service
```

- **View**: widgets. Renders state and forwards user intent. No business logic; only simple conditions, layout, animation, and routing.
- **View model**: holds UI state and exposes commands. In this skill a bloc, cubit, Riverpod notifier, or `ChangeNotifier` is the view model.
- **Use case** (optional): logic that merges several repositories, is very complex, or is reused by several view models.
- **Repository**: the source of truth for one type of data. Turns API models into domain models and handles caching, retries, and errors.
- **Service**: wraps one external source (HTTP endpoint, local database or DAO, preferences, platform plugin). Holds no state. Existing database singletons (`XDb.instance`) count as services: inject them into repositories rather than calling them from widgets or blocs.

Dependencies point one way: each layer knows only the layer to its right. Data flows back as return values and streams. See the [guide](https://docs.flutter.dev/app-architecture/guide).

## FA01 UI does not import the data layer

**Tier:** Hard.

**Why:** a screen that calls a repository cannot be tested without the real data layer, and every API change spreads into widgets. The view model is the only place that should know where data comes from.

**Not this / This**

```dart
// Not this: the screen reaches into the data layer.
class ProfileScreen extends StatelessWidget {
  final repo = UserRepository();
}
```

```dart
// This: the screen only knows its view model.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.viewModel});
  final ProfileViewModel viewModel;
}
```

**Checked by:** `arch-check.sh`.

**Source:** [Do not put logic in widgets; use ViewModels and Views](https://docs.flutter.dev/app-architecture/recommendations).

## FA02 State classes stay free of BuildContext

**Tier:** Hard.

**Why:** a bloc or view model that holds `BuildContext` cannot be unit tested and can outlive the widget it points to. Navigation and dialogs are UI reactions to state, so they belong in the widget layer.

**Not this / This**

```dart
// Not this: the cubit navigates.
Future<void> submit(BuildContext context) async {
  await _orders.place(cart);
  Navigator.of(context).pop();
}
```

```dart
// This: the cubit emits; the widget reacts.
Future<void> submit() async {
  await _orders.place(cart);
  emit(state.copyWith(status: OrderStatus.placed));
}
```

**Checked by:** `arch-check.sh`.

**Source:** [View models](https://docs.flutter.dev/app-architecture/guide).

## FA03 Domain stays pure

**Tier:** Hard.

**Why:** domain models and use cases are shared by the UI and the data layer. If they import Flutter widgets, HTTP clients, services, or API models, every layer depends on everything. Two imports are allowed: `package:flutter/foundation.dart` (for `@immutable`, `listEquals`), and repositories, because the official guide has use cases depend on repositories.

**Not this / This**

```dart
// Not this: a domain model carries a UI type.
import 'package:flutter/material.dart';
class Badge { final Color color; }
```

```dart
// This: a domain value; the UI maps it to a color.
enum BadgeLevel { bronze, silver, gold }
class Badge { final BadgeLevel level; }
```

**Checked by:** `arch-check.sh`.

**Source:** [Domain layer](https://docs.flutter.dev/app-architecture/guide).

## FA04 Dependencies are injected

**Tier:** Hard.

**Why:** a class that constructs its own repository cannot receive a fake in tests, and every caller gets a separate instance with separate caches. Create repositories and services once, in the DI setup, and pass them through constructors.

**Not this / This**

```dart
// Not this: constructed where it is used.
class CartBloc extends Bloc<CartEvent, CartState> {
  final _repo = CartRepository();
}
```

```dart
// This: injected.
class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc({required CartRepository repository}) : _repo = repository, super(CartState());
  final CartRepository _repo;
}
```

**Service locators:** `getIt<T>()` (or `locator<T>()`) is read only in the DI setup and where blocs or view models are created (`BlocProvider(create: ...)`, route builders). A bloc, repository, or service that calls the locator itself hides its dependencies just as `XRepository()` does.

**Static client factories:** a widget or bloc that builds its own client (`GraphQLClientProvider.buildClient()`, `Dio(...)`) is the same problem as constructing a repository: move the construction into the DI setup and inject the result. When a client needs a per-user token, inject a factory (`token → repository`) registered in the DI setup.

**Factory singletons:** a class whose factory constructor returns one shared instance (`factory LocationService() => _instance`) is a lookup, not a new object, but it still cannot be replaced in tests. Treat existing ones as intentional exceptions; give new code an injected instance.

**Checked by:** `arch-check.sh` (DI setup files, `main*.dart`, and provider files are excluded). Locator calls inside state classes are checked by reading, during audits.

**Source:** [Use dependency injection](https://docs.flutter.dev/app-architecture/recommendations).

## FA05 Repositories do not know each other

**Tier:** Hard.

**Why:** repositories that call each other build hidden dependency chains and make each one the owner of data it does not own. Combine repositories one level up, in a view model or a use case.

**Not this / This**

```dart
// Not this: one repository imports another.
import 'user_repository.dart';
class OrderRepository { OrderRepository(this._users); final UserRepository _users; }
```

```dart
// This: a use case combines them.
class PlaceOrderUseCase {
  PlaceOrderUseCase(this._orders, this._users);
  final OrderRepository _orders;
  final UserRepository _users;
}
```

**Checked by:** `arch-check.sh` (an implementation importing its own interface is allowed).

**Source:** [Repositories](https://docs.flutter.dev/app-architecture/guide).

## FA06 Files stay small enough to own

**Tier:** Default. Limit: 800 lines for repositories and state classes, unless `ARCHITECTURE.md` sets another number.

**Why:** a very large repository mixes many data types, so every change risks unrelated features and merge conflicts. The guide recommends one repository per type of data.

**Not this / This**

```dart
// Not this: one repository for everything.
class AppRepository { /* users, orders, invoices, settings... */ }
```

```dart
// This: one repository per data type.
class OrderRepository { /* orders */ }
class InvoiceRepository { /* invoices */ }
```

**Checked by:** `arch-check.sh`.

**Source:** [Repositories](https://docs.flutter.dev/app-architecture/guide).

## FA07 Data models stay in the data layer

**Tier:** Conditional. The recommendations page says to use separate API and domain models in large apps.

**Why:** when a widget renders an API response type or a database row class, a backend field rename or a schema change breaks the UI. The repository maps these data models to domain models so the rest of the app only sees the shape it needs. The rule covers both API models and local database models, even when a project keeps them in one folder.

**Not this / This**

```dart
// Not this: the widget renders the API type.
Text(response.payload?.displayName ?? '')
```

```dart
// This: the repository maps; the widget renders a domain model.
Text(user.name)
```

**Checked by:** audit only.

**Source:** [Create separate API models and domain models](https://docs.flutter.dev/app-architecture/recommendations).

## FA08 Repositories have an interface

**Tier:** Hard for new repositories, unless `ARCHITECTURE.md` decides otherwise.

**Why:** an abstract repository lets tests and different environments (development, staging) swap the implementation without touching callers.

**Not this / This**

```dart
// Not this: callers depend on the concrete class.
class UserRepository { Future<User> fetch(String id) async { /* ... */ } }
```

```dart
// This: callers depend on the interface.
abstract interface class UserRepository { Future<User> fetch(String id); }
class RemoteUserRepository implements UserRepository { /* ... */ }
```

**Checked by:** audit only.

**Source:** [Use abstract repository classes](https://docs.flutter.dev/app-architecture/recommendations).

## Default and conditional guidance

- **Unidirectional data flow** (Hard): state flows from the data layer to the UI; events flow from the UI to the data layer. [Guide](https://docs.flutter.dev/app-architecture/guide)
- **Immutable models** (Hard): state and domain models are immutable. Generating them with freezed or built_value is Default, not required. [Recommendations](https://docs.flutter.dev/app-architecture/recommendations)
- **Result type** (Default): services and repositories return a `Result` instead of throwing into the UI. Follow the project's existing error pattern if it has one. [Result pattern](https://docs.flutter.dev/app-architecture/design-patterns/result)
- **Use cases** (Conditional): add one only when logic merges several repositories, is very complex, or is reused by several view models. Otherwise the view model calls repositories directly. [Guide](https://docs.flutter.dev/app-architecture/guide)
- **Commands** (Default): expose user actions as commands that carry running, error, and completed state. Blocs and Riverpod notifiers already cover this; do not add a command class on top. [Recommendations](https://docs.flutter.dev/app-architecture/recommendations)
- **Error text** (Default): state classes carry an error *type* (an enum or sealed class), not a user-facing sentence. The widget turns the type into localized text. If the project already stores messages in state, follow it, and keep new messages out of repositories.
- **go_router** (Default) for new apps. Never migrate an existing router as part of an architecture fix. [Recommendations](https://docs.flutter.dev/app-architecture/recommendations)

## When the project disagrees

The project's documented decision wins. A pattern that conflicts with these principles but is used consistently and on purpose is a decision too: follow it, and write it into `ARCHITECTURE.md` at the next audit so the next agent does not have to guess.
