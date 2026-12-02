# BLoC and Cubit

How the principles apply when the project uses `flutter_bloc`.

## Mapping

| Official term | BLoC term |
|---|---|
| View | Widget using `BlocBuilder`, `BlocSelector`, `BlocListener`, or `BlocConsumer` |
| View model | `Bloc` or `Cubit` |
| UI state | The state class |
| Command | An event (`Bloc`) or a method (`Cubit`) |
| Repository, service | Unchanged |

## Rules in this library

- **Cubit or Bloc.** Use a Cubit when state changes come from direct method calls (forms, toggles, simple loads). Use a Bloc when events need transformation (debounce, `droppable`, `sequential`) or when a traceable event log matters. Follow the project's habit when both would work.
- **Scope.** One bloc per screen or flow. App-wide blocs (session, authentication, connectivity) live in one shared folder, and `ARCHITECTURE.md` lists them under Intentional exceptions so they are not mistaken for misplaced code. A new screen reuses an app-wide bloc when it shows the same data under the same rules; it gets its own bloc when it needs different filtering, loading, or state.
- **Dependencies.** A bloc receives repositories (or use cases) through its constructor. Provide it with `BlocProvider(create: ...)`, reading dependencies from the project's DI (`getIt<T>()`, `context.read<T>()`). Never construct a repository inside a bloc (FA04).
- **Bloc to bloc.** Blocs do not hold references to other blocs. Share data through a repository stream that both listen to, or react in the widget layer: a `BlocListener` on bloc A adds an event to bloc B.
- **Immutable state.** State and event classes have `final` fields and value equality (`Equatable` or freezed). Change state with `copyWith` and a new list, never by mutating the old one.
- **Side effects.** Navigation, dialogs, and snackbars happen in a `BlocListener` (with `listenWhen`) reacting to a state change, never inside the bloc (FA02).
- **Errors.** A repository failure becomes a state (`status: failure`, plus a message or error type). Exceptions do not reach the widget.

## Common mistakes

**The bloc holds `BuildContext`.**

```dart
// Not this
void onSaved(BuildContext context) => Navigator.of(context).pop();
```

```dart
// This: emit, then react in the widget
emit(state.copyWith(status: FormStatus.saved));
// BlocListener<FormCubit, FormState>(
//   listenWhen: (a, b) => b.status == FormStatus.saved,
//   listener: (context, _) => Navigator.of(context).pop(), ...)
```

**The widget fetches data and hands the result to the bloc.**

```dart
// Not this
final items = await getIt<CartRepository>().items();
context.read<CartBloc>().add(CartLoaded(items));
```

```dart
// This: the bloc owns the call
context.read<CartBloc>().add(const CartRequested());
```

**The bloc is created inside `build` without a provider.**

```dart
// Not this: a new bloc on every rebuild, never closed
Widget build(BuildContext context) => _View(bloc: CartBloc(repository: getIt()));
```

```dart
// This
BlocProvider(create: (_) => CartBloc(repository: getIt()), child: const _View());
```

**State is mutated in place.**

```dart
// Not this: BlocBuilder sees an equal state and does not rebuild
state.items.add(item);
emit(state);
```

```dart
// This
emit(state.copyWith(items: [...state.items, item]));
```

**`emit` after the bloc is closed.**

```dart
// Not this: throws when the screen closed while the request was running
final user = await _users.fetch(id);
emit(state.copyWith(user: user));
```

```dart
// This
final user = await _users.fetch(id);
if (isClosed) return;
emit(state.copyWith(user: user));
```
