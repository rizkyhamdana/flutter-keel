# Riverpod

How the principles apply when the project uses Riverpod (`flutter_riverpod`, `hooks_riverpod`, or `riverpod_generator`).

## Mapping

| Official term | Riverpod term |
|---|---|
| View | `ConsumerWidget`, `ConsumerStatefulWidget`, or `HookConsumerWidget` |
| View model | `Notifier` or `AsyncNotifier` (or a generated `@riverpod` class) |
| UI state | The notifier's state, often an `AsyncValue` |
| Dependency injection | Providers for services and repositories |
| Repository, service | Unchanged, exposed through providers |

## Rules in this library

- **Providers are the DI setup.** Services and repositories are exposed as providers. Keep those providers in `*_providers.dart` files or a `providers/` folder: `arch-check.sh` excludes them from FA04, because constructing a repository inside a provider is correct. If the project already declares a repository's provider in the repository's own file, the audit adds those files to the FA04 exclude instead. If notifiers live in the same folder as provider declarations, exclude the declaration files by name, not the folder, and drop `return` from the FA04 pattern so provider bodies (`return XService(ref.read(...))`) are not counted.
- **Notifiers read repositories.** A notifier gets repositories with `ref.watch` in `build` or `ref.read` in methods.
- **Widgets watch notifiers only.** A widget never reads a repository or service provider (the Riverpod form of FA01).
- **`watch` in build, `read` in callbacks.** Use `ref.watch` inside `build` and `ref.read` inside event handlers. Never call `ref.read` inside `build`.
- **Side effects with `ref.listen`.** Navigation, dialogs, and snackbars happen in `ref.listen` in the widget, never in the notifier (FA02).
- **`AsyncValue` carries loading and error.** Do not keep parallel `isLoading` or `error` fields next to an `AsyncValue`.

## Common mistakes

**The widget calls the repository.**

```dart
// Not this
onPressed: () => ref.read(userRepositoryProvider).updateName(name),
```

```dart
// This
onPressed: () => ref.read(profileNotifierProvider.notifier).updateName(name),
```

**`ref.read` inside `build`.**

```dart
// Not this: the widget never rebuilds when the value changes
Widget build(BuildContext context, WidgetRef ref) {
  final profile = ref.read(profileNotifierProvider);
```

```dart
// This
  final profile = ref.watch(profileNotifierProvider);
```

**The notifier takes `BuildContext`.**

```dart
// Not this
Future<void> logout(BuildContext context) async { /* ... */ context.go('/login'); }
```

```dart
// This: change state; the widget listens
ref.listen(sessionNotifierProvider, (_, next) {
  if (next.value == null) context.go('/login');
});
```

**State mutated in place.**

```dart
// Not this
state.value!.items.add(item);
```

```dart
// This
state = AsyncData(state.requireValue.copyWith(items: [...state.requireValue.items, item]));
```
