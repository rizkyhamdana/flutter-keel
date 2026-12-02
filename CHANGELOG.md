# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/).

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
