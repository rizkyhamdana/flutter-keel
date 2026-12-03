---
name: keel-audit
description: Runs a flutter-keel architecture audit of this Flutter app and writes ARCHITECTURE.md, .arch-baseline, and scripts/arch-check.sh. Use only when the user runs /keel-audit or asks for the keel-audit command by name.
disable-model-invocation: true
argument-hint: "[report-only]"
---

# /keel-audit

Run the audit mode of the flutter-keel skill.

1. Load the `flutter-keel` skill (its file is `../flutter-keel/SKILL.md` next to this folder). If it is not installed, stop and tell the user to run `npx skills add rizkyhamdana/flutter-keel`.
2. Follow its Step 0, then its Audit mode and `references/audit.md`, step by step.
3. If the user passed `report-only`, show the report and write no files.
4. End with the audit report in the format `references/audit.md` gives, then one line naming the next command to try: `/keel-fix` with the first rule in the fix order.
