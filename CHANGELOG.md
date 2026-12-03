# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/).

## [1.3.0] - 2026-12-03

### Added
- `.arch-baseline` records, next to each listed file, how many of its lines break the rule (`FA01:lib/cart_page.dart=3`). `arch-check.sh` fails when a listed file's number goes up, shown as `DEEPER` with a `deeper:` line, so a new violation in a file that already breaks a rule no longer passes. Lower numbers show as `fewer:` and are locked in with `--update`. Suggested by Jen Johns John ([#1](https://github.com/rizkyhamdana/flutter-keel/issues/1)).
- `/keel-check` explains `DEEPER` and `fewer:` lines.

### Changed
- Baselines written before 1.3.0 keep working: files without a number are not compared until the next `--update` fills it in. FA06 (file length) lists files without a number.

## [1.2.1] - 2026-12-03

### Fixed
- `/keel-init` was skipped by `npx skills add` because its description was not valid YAML (an unquoted `: `). Lint now parses every skill's frontmatter as YAML.

## [1.2.0] - 2026-12-03

### Added
- Commands, as small user-invoked skills that run a mode of `flutter-keel`: `/keel-audit` (with `report-only`), `/keel-check` (runs the ratchet and explains each result), `/keel-fix [rule, file, or feature]`, and `/keel-init [state library]`. Guardrail mode stays automatic. Plain requests still work.
- README: a Commands section, including the plugin form (`/flutter-keel:keel-audit`).

## [1.1.0] - 2026-12-03

Fixes and guidance from audits of four public Flutter apps (Compass, LocalSend, Bagisto mobile, Ente Photos). Results are in `docs/proof/`.

### Added
- Guidance for state libraries the skill does not name, for apps with no state library, and for apps with no repository layer (`legacy.md`, `detection.md`).
- Audit: a Script tuning section in the report, a miss check for FA03, guidance for composition pages and provider folders, and a churn fallback command for shallow clones.
- Guidance for static client factories and token-bound repositories (inject a factory).
- `docs/proof/`: audit outputs, a with/without comparison, and reproduction steps.

### Changed
- FA03 also flags domain imports of `material_ui`, `cupertino_ui`, and the app's `ui/` folder.
- FA01 also flags imports from a `db/` folder.
- `.mapper.dart` files are treated as generated.
- The audit's write list now names the `.gitattributes` line it adds.

### Fixed
- FA04 caught no construction formatted onto its own line after `=>`.

## [1.0.0] - 2026-12-03

First stable release. The rule IDs, the `.arch-baseline` format, the `arch-check.sh` command line, and the `ARCHITECTURE.md` sections are now the public contract (see Stability in the README).

### Added
- `arch-check.sh` names files that newly break a rule even when the count did not rise (a fix in one file and a new violation in another), with a warning. The check still passes.
- Guidance for error text and localization: state carries an error type, the UI builds the message.
- README: Stability section, tested install details for `npx skills add`, `.gitattributes` advice for the baseline.
- Brand kit in `brand/`: logo, glyphs, lockups, banner, social preview, favicon, colour tokens, and a usage guide, all generated from `brand/source/build.py`.

### Changed
- FA07 covers database models as well as API models.
- FA03 also flags domain imports of `*_service.dart`, `*_data_source.dart`, `*_dto.dart`, `*_api_model.dart`, and `*_response.dart` files, so feature-first layouts are covered.
- CI uses `actions/checkout@v5`.

### Fixed
- FA05 no longer counts imports of shared `base_` or `abstract_` repository classes.
- FA01 counts a bare relative `'api_client.dart'` import.
- Generated `.gen.dart`, protobuf, chopper, and `app_localizations` files are skipped.
- Scaffold mode makes the copied script executable before running it.

## [0.1.0] - 2026-12-03

### Added
- `flutter-keel` skill: contract reading, light detection, guardrail, audit, refactor, and scaffold modes.
- Rules FA01 to FA08 mapped to the official Flutter architecture guidance.
- References for BLoC/Cubit, Riverpod, Provider, and legacy patterns.
- `arch-check.sh` ratchet template and `ARCHITECTURE.md` template.
- Plugin manifests for Claude Code, Codex, and Cursor.
