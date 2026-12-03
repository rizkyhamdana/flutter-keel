# Detection

Use this when the project has no `ARCHITECTURE.md`. The goal is to learn the project's pattern cheaply, in at most five commands, and then follow it. This is not an audit: do not count violations here.

## The five commands

1. `grep -E '^\s+(flutter_bloc|bloc|flutter_riverpod|riverpod|hooks_riverpod|provider|get|refena_flutter|mobx|signals|get_it|injectable|go_router|auto_route|freezed|dio|http):' pubspec.yaml`
2. `ls lib/`
3. `ls lib/*/ | head -50`
4. `find lib -name '*_page.dart' -o -name '*_screen.dart' | head -5`
5. Read one screen file from command 4 and follow its imports one level down: which state class it uses, and which repository that state class uses.

## Reading the results

| Signal | Conclusion |
|---|---|
| `flutter_bloc` or `bloc` | BLoC/Cubit. Load `state/bloc.md`. |
| `flutter_riverpod`, `riverpod`, or `hooks_riverpod` | Riverpod. Load `state/riverpod.md`. |
| `provider` and no Riverpod | Provider/ChangeNotifier. Load `state/provider.md`. |
| `get` | GetX. Load `legacy.md`. |
| Another state library (`refena`, `mobx`, `signals`) or none | Load `legacy.md`, then the closest state reference it names. |
| Two or more state libraries | Mixed project. Follow the library the touched feature uses. Load `legacy.md`. |
| `lib/ui/` and `lib/data/` | Hybrid layout (official). |
| `lib/features/<name>/data/` | Feature-first layout. |
| `lib/data/` and `lib/feature/` or `lib/features/` without `data/` inside features | Hybrid layout with different folder names. |
| `lib/services/` or `lib/provider/` but no `repositories/` | Possibly no repository layer. See `legacy.md`. |
| `get_it` or `injectable` | Service locator DI. Find the registration file: `find lib -name '*locator*' -o -name '*injection*' -o -name 'dependencies.dart' -o -path '*/di/*'`. If repositories are also constructed once in a router or app widget and passed down, that file is part of the composition root too. |
| Riverpod with no `get_it` | Providers are the DI setup. |
| Provider with no `get_it` | `MultiProvider` in `main.dart` or a `dependencies.dart` file is the DI setup. |

## What to remember for the session

Carry these four facts until the task ends:

1. The state management library.
2. The layout (hybrid, feature-first, or mixed).
3. The DI mechanism and the file where dependencies are registered.
4. Where one feature keeps its screen, its state class, and its repository, as concrete paths.

New files go where the matching files of that sample feature are. At the end of the task, offer to run an audit that writes these facts into `ARCHITECTURE.md`.
