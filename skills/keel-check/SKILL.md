---
name: keel-check
description: Runs scripts/arch-check.sh in this Flutter app and explains the result in plain language. Use only when the user runs /keel-check or asks for the keel-check command by name.
disable-model-invocation: true
---

# /keel-check

Check the architecture ratchet and explain it. This command reads and reports; it changes no files.

1. Load the `flutter-keel` skill (its file is `../flutter-keel/SKILL.md` next to this folder) for the rule meanings. If it is not installed, stop and tell the user to run `npx skills add rizkyhamdana/flutter-keel`.
2. If `scripts/arch-check.sh` or `.arch-baseline` is missing, say the project has no baseline yet and suggest `/keel-audit`. Stop.
3. Run `scripts/arch-check.sh` and show its output.
4. Explain each line that is not `ok`:
   - `UP`: open each `new:` file, say which line breaks the rule and why, and give the fix from `references/refactor.md`. Suggest `/keel-fix <rule> <file>`.
   - `DEEPER`: a file that already broke the rule now has more lines that break it. Open each `deeper:` file, show the new lines, and give the fix as for `UP`. If the diff only reformatted the file, say so: the user can raise that file's number in `.arch-baseline` by hand.
   - `down` or `fewer:`: say which files were fixed and that `scripts/arch-check.sh --update` locks in the lower numbers. Run it only if the user agrees.
   - `warning`: name the files that newly break a rule while others were fixed or renamed.
5. End with one line: passed or failed, and the single most useful next step.
