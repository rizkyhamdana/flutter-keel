---
name: keel-init
description: Sets up a new Flutter app on the official Flutter architecture with flutter-keel, including the folder layout, ARCHITECTURE.md, and a zero baseline. Use only when the user runs /keel-init or asks for the keel-init command by name.
disable-model-invocation: true
argument-hint: "[state library, for example bloc or riverpod]"
---

# /keel-init

Run the scaffold mode of the flutter-keel skill.

1. Load the `flutter-keel` skill (its file is `../flutter-keel/SKILL.md` next to this folder). If it is not installed, stop and tell the user to run `npx skills add rizkyhamdana/flutter-keel`.
2. If `lib/` already holds app code beyond the default `main.dart`, this is not a new app: suggest `/keel-audit` instead and stop.
3. Use the state library the user passed. If none was passed, ask once (BLoC/Cubit, Riverpod, or Provider).
4. Follow its Scaffold mode step by step.
5. End with the list of decisions made by default, so the user can review them.
