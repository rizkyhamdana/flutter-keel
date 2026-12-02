# Architecture

This file is the architecture contract for this app. AI agents read it before changing code; people read it before review. Decisions here override generic advice. Counts live in `.arch-baseline`; run `scripts/arch-check.sh` to compare.

## Stack

- State management: <flutter_bloc | flutter_riverpod | provider | other>
- Dependency injection: <get_it | riverpod providers | provider | constructor only>, registered in `<path>`
- Navigation: <go_router | auto_route | Navigator>
- Models: <freezed | json_serializable | hand-written>

## Structure

- Layout: <hybrid | feature-first | mixed>
- Screens: `<path pattern>`
- State classes: `<path pattern>`
- Repositories: `<path pattern>`
- Services and API clients: `<path pattern>`
- Domain models: `<path pattern>`

## Decisions

- Use cases: <not used; view models call repositories | used when logic merges repositories or is reused | required everywhere>
- Errors: <Result type | exceptions mapped in the repository | other>
- Repository interfaces: <abstract class for every repository | only where tests need a fake>

## Intentional exceptions

Patterns that look like violations but are team decisions. Agents must not "fix" these. Write "None." if there are none.

- <path or pattern>: <why>

## Known debt

Existing violations. Do not add more; fix them when you touch the file and the fix fits the task. Write "None." when every count in `.arch-baseline` is zero.

- <rule ID> <title>: <how to handle when touching the file, for example "move the call into the screen's state class">
