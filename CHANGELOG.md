# Changelog

All notable changes, for developers. What a user can now do, in plain words, is in [`docs/whats-new.md`](docs/whats-new.md).

The format follows [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/), and where the project gives out versions they follow
[Semantic Versioning](https://semver.org/).
Each line names its milestone and slice, for example "M1, S-012: …", so that the brief and the reports can be found. Two lines are usually
enough: the detail is in the slice's report.

## [Unreleased]

### Added

### Changed

- M0, tools: the project's set-up is version 1.4.0; a slice runs only its own tests, and `verify.mjs --checkpoint` runs all of them every few slices.
- M0, API: an idle connection stays open for 75 seconds (`IDLE_CONNECTION_SECONDS`), so that no request is lost as it closes.

### Fixed

### Security
