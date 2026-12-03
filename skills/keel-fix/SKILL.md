---
name: keel-fix
description: Pays down one piece of recorded architecture debt in this Flutter app with a small, verified refactor. Use only when the user runs /keel-fix or asks for the keel-fix command by name.
disable-model-invocation: true
argument-hint: "[rule, file, or feature]"
---

# /keel-fix

Run the refactor mode of the flutter-keel skill on one target.

1. Load the `flutter-keel` skill (its file is `../flutter-keel/SKILL.md` next to this folder). If it is not installed, stop and tell the user to run `npx skills add rizkyhamdana/flutter-keel`.
2. Pick the target:
   - The user named a rule, file, or feature (for example `/keel-fix FA01 cart`): use it.
   - Nothing named: take the first rule in the fix order of the last audit (`ARCHITECTURE.md` Known debt), propose the first file, and ask before changing it.
   - No `.arch-baseline` yet: suggest `/keel-audit` first and stop.
3. Apply one recipe from `references/refactor.md` to that target, as one small change set.
4. Verify with `flutter analyze`, the existing tests, and `scripts/arch-check.sh`. If counts went down, run `scripts/arch-check.sh --update`.
5. Stop where the recipe says to stop and ask. Report what changed, the verification results, and the new counts.
