# Structure

flutter-keel supports two layouts. In an existing app, use the one that is already there. For a new app, recommend the hybrid layout from the official guidance unless the team prefers feature-first.

## Hybrid (official)

The layout of the official case study: UI grouped by feature, data and domain grouped by type.

```
lib/
├── ui/
│   ├── core/
│   │   ├── ui/            shared widgets
│   │   └── themes/
│   └── <feature>/
│       ├── view_models/   bloc, cubit, notifier, or view model
│       └── widgets/       <feature>_screen.dart and its widgets
├── domain/
│   └── models/            domain models
├── data/
│   ├── repositories/
│   ├── services/
│   └── model/             API models
├── config/                DI setup (dependencies.dart)
├── routing/
└── utils/
```

Why it is split this way: a screen belongs to one feature, but a repository is usually shared by several features. Putting repositories under `data/` means no feature has to import another feature's folder to reach shared data. Source: [case study](https://docs.flutter.dev/app-architecture/case-study).

## Feature-first

Every feature owns its layers.

```
lib/
├── core/                  shared widgets, theme, DI setup, shared data
│   └── data/
├── features/
│   └── <feature>/
│       ├── data/          repositories, services, API models
│       ├── domain/        domain models, repository interfaces, use cases
│       └── presentation/  screens, widgets, state classes
```

Rule for shared data: a repository used by two or more features moves to `lib/core/data/` (or the project's shared folder). A feature never imports another feature's `data/` folder.

## Where a new file goes

| File | Hybrid | Feature-first |
|---|---|---|
| Screen | `lib/ui/<feature>/widgets/<feature>_screen.dart` | `lib/features/<feature>/presentation/<feature>_screen.dart` |
| Widget used by one screen | `lib/ui/<feature>/widgets/` | `lib/features/<feature>/presentation/widgets/` |
| Widget used by several features | `lib/ui/core/ui/` | `lib/core/widgets/` |
| State class | `lib/ui/<feature>/view_models/` | `lib/features/<feature>/presentation/<bloc or state folder>/` |
| Repository interface | `lib/data/repositories/<name>_repository.dart` | `lib/features/<feature>/domain/` |
| Repository implementation | `lib/data/repositories/<name>_repository_<impl, remote, or local>.dart` | `lib/features/<feature>/data/` |
| Service | `lib/data/services/` | `lib/features/<feature>/data/` |
| API model | `lib/data/model/` | `lib/features/<feature>/data/models/` |
| Domain model | `lib/domain/models/` | `lib/features/<feature>/domain/` |
| Use case | `lib/domain/use_cases/` | `lib/features/<feature>/domain/` |

When the project uses different folder names (`feature/` instead of `features/`, `repository/` instead of `repositories/`), keep the project's names and the same relationships.

## Mixed projects

Many production apps have both layouts, or a different layout per generation of features.

- Inside a feature you are changing, follow that feature's local pattern.
- New features follow `ARCHITECTURE.md`. If it is missing, follow the most recent feature, and ask once if two patterns are equally common.
- Never move existing files as a side effect of a feature task. Moving files is a refactor; see `refactor.md`.
