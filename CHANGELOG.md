# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.0] — 2026-12-07

### Breaking changes

* `localize_resolve_locale` reports `matched_locale_id` where it reported `cldr_locale_id`, following the rename in Localize 1.12, and its validate stage also reports the tag's `resolved_locale_id`.

* The `localize_invoke` allowlist names `Localize.Locale.matched_locale_id_from/1` and `Localize.validate_cldr_calendar_type/1` in place of the `cldr_locale_id_from/1` and `validate_calendar/1` that Localize 1.12 renamed.

### Changed

* Requires `localize ~> 1.12`, and `calendrical ~> 2.6`, `localize_web ~> 1.7` and `localize_sql ~> 2.1` when those optional packages are present. Version 0.2.0 does not compile against Localize 1.12.

### Fixed

* `localize_atoms` with `collection: "calendars"` no longer fails when Calendrical is loaded. It lists the CLDR calendar types Localize knows, which is the whole set with or without Calendrical.

* `localize_atoms` no longer fails for `units`, `unit_categories` and `unit_usages`, whose members are strings rather than atoms.

* `localize_validate` with `kind: "calendar"` calls `Localize.validate_cldr_calendar_type/1`, the name Localize 1.12 gives the CLDR calendar type validator.

## [0.2.0] — 2026-07-31

### Added

* `localize_sql` is indexed when loaded, adding an `Ecto` group to `localize_browse` and its Ecto types and DDL helpers to `localize_search`.

### Changed

* Requires `localize ~> 1.0`, and `calendrical ~> 1.0` / `localize_web ~> 1.0` when those optional packages are present.

* Optional packages are detected from the application spec rather than a marker module, so detection matches what is actually indexed.

### Fixed

* The server reports the package version rather than a hard-coded `"0.1.0"`.

* `localize_web` and `localize_sql` modules are indexed in full. Both publish most modules under `Localize.*`, which the previous single-prefix filter discarded: `localize_web` contributed 1 of 15 modules and `localize_sql` 12 of 22.

* `localize_web` modules are grouped under `Web` instead of `Other`.

* Module and function names from tool parameters no longer create atoms. An unknown name resolves to the same not-found result via `String.to_existing_atom/1`.

## [0.1.0] — 2026-07-15

Initial release: a Model Context Protocol server (stdio transport, built on [anubis_mcp](https://hex.pm/packages/anubis_mcp)) exposing the Localize API to AI agents through eleven tools.

### Highlights

* **Discovery:** `localize_search` (multi-word keyword search over the documented API), `localize_browse` (modules by documentation group).
* **Documentation:** `localize_doc` (full `@doc` / `@spec`), `localize_examples` (curated snippets for formatting and for `~t` / Gettext / Phoenix / LiveView translation setup).
* **Schema:** `localize_options`, `localize_atoms`, `localize_errors`.
* **Resolution:** `localize_resolve_locale`, `localize_validate`.
* **Live invocation:** `localize_invoke` (allowlisted read-only functions, 5 s timeout, 64 MB heap cap) and `localize_term_grammar` (the JSON ↔ Elixir term grammar).

Calendrical and localize_web are detected at boot and folded into search / browse / doc / atoms when present. Only the documented API surface is indexed: hidden modules and functions are invisible to every tool. See the [README](https://hexdocs.pm/localize_mcp/readme.html) for installation and the [Host configuration guide](https://hexdocs.pm/localize_mcp/host_configuration.html) for wiring into Claude Code, Claude Desktop, Codex CLI, ChatGPT, and Zed.
