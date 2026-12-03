# Audit

An audit measures the architecture of an existing app and records the result so the next change can be checked against it. It is read-only on source code. It writes three files and one line:

- `ARCHITECTURE.md`, from `templates/ARCHITECTURE.md`
- `.arch-baseline`, written by the script
- `scripts/arch-check.sh`, from `templates/arch-check.sh`
- the line `.arch-baseline text eol=lf` in the `.gitattributes` next to the app's `pubspec.yaml` (created if missing)

"Audit the architecture" means the full audit, including these three files. If the user asks only for a report or a review, show the report and ask before writing the files.

## Steps

1. **Learn the project.** Run the detection in `detection.md` and read any existing `ARCHITECTURE.md`. Find the composition root: the file or files that construct repositories and services once and hand them out. It is usually the DI registration file, but it can be a router or an app-level widget.
2. **Install the script.** If `scripts/arch-check.sh` is missing, copy `templates/arch-check.sh` there and run `chmod +x scripts/arch-check.sh`.
3. **Tune the rule paths** in the script's `rules()` function to this project. Change patterns, never rule IDs. If a change alters what a rule covers, update its description string to match. You may also add generated-file suffixes the project uses to `GENERATED_RE`. Nearly every project needs some tuning: the defaults know common names, not the project's own data-access classes.
   - FA01 include: every folder and file suffix that holds UI in this project (screens, sheets, dialogs, cards, shared base widgets).
   - FA01 pattern: add the project's own data-access names: API helpers, local database classes (`XDb`, DAOs, preference wrappers).
   - FA02 include: the project's state class file pattern.
   - FA04 exclude: the composition root files found in step 1.
   - FA04 pattern: a factory singleton (`factory X() => _instance`) is a lookup, not a new object. Leave it out of the pattern by listing the class names the project really constructs, and record the singletons under Intentional exceptions so the team can confirm.
   - FA05 include: where repositories live. Implementations named `<name>_repository_<suffix>.dart` (`_impl`, `_remote`, `_local`) may import their own `<name>_repository.dart`; check other naming schemes by hand.
   - A widget whose only job is to build view models from DI (a "container" or route builder) is composition, not an FA01 violation: exclude it and list it under Intentional exceptions.
   - When pages commonly read a repository from context only to hand it to `BlocProvider`, match repository *calls* (`repository.fetch(`, `XRepository(`) in FA01 instead of repository *imports*, so composition is not counted.
   - When providers or DI declarations live in the same folder as notifiers (`lib/provider/`), exclude the declaration files by name rather than the whole folder, or the folder hides real violations.
4. **Count.** Run `scripts/arch-check.sh --update` and read the counts. On a first audit, rerun `--update` as often as tuning needs: if tuning raises a count and the script refuses, delete `.arch-baseline` and run `--update` again. The baseline becomes binding when you write `ARCHITECTURE.md` in step 7.
5. **Check for false alarms.** For every rule with a non-zero count, open at least three listed files (all of them when fewer are listed) and confirm each is a real violation. If a pattern produces false alarms, narrow it and repeat step 4.
6. **Check for misses.** Search all of `lib/` for what each rule is about, and compare with the script's list:
   - FA01: `grep -rlE 'Repository|Db\.instance|ApiService|ApiHelper' lib/` restricted to UI files.
   - FA04: `grep -rnE '[A-Z][A-Za-z0-9]*(Repository|Service|Client)[A-Za-z0-9]*\(' lib/` outside the composition root. Add the project's own service and client class names to the FA04 pattern.
   - FA02: state classes that reach a global navigator, `Get.` helpers, or a stored context.
   - FA03: domain files importing anything under `ui/`, Flutter UI packages (`material`, `material_ui`, `cupertino_ui`), storage packages, or services.
   Files that are real violations but missing from the list mean a pattern is too narrow: widen it and repeat step 4.
7. **Check the audit-only rules by reading.**
   - FA07: in UI files, look for imports of API or database model files (`*_response.dart`, `*_dto.dart`, `*_api_model.dart`, the project's model folder, or database row classes). Report it as "about N files" and say whether the app has domain models at all.
   - FA08: list the repositories and check which have an `abstract class` or `abstract interface class` that callers depend on. Report it as "N of M repositories".
8. **Write `ARCHITECTURE.md`** from the template: stack, structure, decisions, intentional exceptions, and one Known debt line per non-zero rule with how to handle it when touching a file.
   - Decisions for new code: when the project uses more than one state library, record the dominant one as the default for new code and mark it "to be confirmed by the team" in the report. A second library used by one or two classes is an intentional exception, not a split.
   - Do not invent decisions the code does not show. Write "Not decided" instead.
9. **Report** in the format below.

## Report format

```markdown
## Architecture audit — <date>

Detected: <state library> · <layout> · <DI mechanism and composition root>

| Rule | Count | Was | Examples |
|---|---|---|---|
| FA01 UI imports the data layer | 42 | – | `lib/feature/a/a_page.dart`, `lib/feature/b/b_page.dart`, `lib/widget/c_card.dart` |
| FA02 State class uses BuildContext | 0 | – | |
| FA03 Domain imports Flutter UI, services, or API models | n/a (no domain layer) | – | |
| FA04 Constructed outside DI | 17 | – | … |
| FA05 Repository imports repository | 2 | – | … |
| FA06 File over 800 lines | 3 | – | … |
| FA07 Data model in widgets | about 30 files | | … |
| FA08 Repository without interface | 9 of 12 | | … |

### Fix order
1. <rule>: <why first, in one line: impact and cost>

### Intentional exceptions recorded
- <path or pattern>: <reason>

### Script tuning
- <rule>: <pattern change and why>

### Other findings
- <debt no rule covers: global mutable state, a data layer importing UI or state classes, large files outside FA06's scope, data access in non-UI helpers>

### Not checked
- <anything skipped and why>
```

- Use `–` in the Was column on a first audit.
- Write `n/a` with a reason when a rule cannot apply (no domain layer, no repositories), so 0 always means clean.
- FA06 covers repositories and state classes only. Report other very large files (routers, `main.dart`, pages) under Other findings.

## Prioritizing

Order the fix list by:

1. Rules that block testing: FA04, then FA01.
2. Rules that spread change: FA05, then FA07.
3. Size: FA06.
4. FA08 and FA03 when they block a fake in tests.

Inside a rule, start with the files that change most often:

```bash
git log --format= --name-only --since=6.months -- lib | sort | uniq -c | sort -rn | head -20
```

When the history is too short to show churn (a shallow or squashed clone), start with shared base classes and the files imported by the most other files:

```bash
grep -rhoE "^import '[^']+'" lib | sort | uniq -c | sort -rn | head -20
```

## Re-audit

Run steps 4 to 9 again. Before step 4, save the current `.arch-baseline` so the report's Was column shows the previous counts. Never raise a number in `.arch-baseline` during a re-audit: if a count went up, report it as a finding.

## Optional CI and pre-commit

GitHub Actions step:

```yaml
- name: Architecture ratchet
  run: scripts/arch-check.sh
```

Git pre-commit hook (`.git/hooks/pre-commit`, executable):

```bash
#!/bin/sh
scripts/arch-check.sh || exit 1
```
