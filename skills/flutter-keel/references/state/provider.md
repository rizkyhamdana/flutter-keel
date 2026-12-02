# Provider and ChangeNotifier

How the principles apply when the project uses `provider` with `ChangeNotifier` view models, as the official Compass sample does. Source: [UI layer case study](https://docs.flutter.dev/app-architecture/case-study/ui-layer).

## Mapping

| Official term | Provider term |
|---|---|
| View | Widget using `ListenableBuilder` (or `Consumer`, `context.watch`) |
| View model | Class extending `ChangeNotifier` |
| UI state | Read-only getters on the view model |
| Command | A method, or a `Command0`/`Command1` object if the project uses them |
| Dependency injection | `MultiProvider` at the app root; `context.read()` when building view models |

## Rules in this library

- **Repositories are private fields** of the view model, passed through its constructor. The view cannot reach them.
- **Notify after each change.** Call `notifyListeners()` after every state change the view must see.
- **Expose read-only state.** Private fields with public getters; lists as `UnmodifiableListView`.
- **Build view models outside `build`.** Create them in the router or in a provider, never in a widget's `build` method.
- **Clean up.** Cancel stream subscriptions and timers in `dispose()`.

## Common mistakes

**The widget reads a repository from the tree.**

```dart
// Not this
final repo = context.watch<BookingRepository>();
```

```dart
// This: the view model owns the repository
final viewModel = context.watch<BookingViewModel>();
```

**Public mutable fields.**

```dart
// Not this: the view can change state without notifying
List<Booking> bookings = [];
```

```dart
// This
List<Booking> _bookings = [];
UnmodifiableListView<Booking> get bookings => UnmodifiableListView(_bookings);
```

**Forgetting `notifyListeners`.**

```dart
// Not this: the screen never updates
Future<void> load() async { _bookings = await _repo.list(); }
```

```dart
// This
Future<void> load() async { _bookings = await _repo.list(); notifyListeners(); }
```

**The view model is created in `build`.**

```dart
// Not this: a new view model, and a new request, on every rebuild
Widget build(BuildContext context) => BookingScreen(viewModel: BookingViewModel(repo: context.read()));
```

```dart
// This: create it once, in the route or a provider
GoRoute(path: '/booking', builder: (context, _) => BookingScreen(viewModel: BookingViewModel(repo: context.read())));
```
