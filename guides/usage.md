# Using the Localize MCP server

A walk-through of what the server is for, how to install it, how to wire it into an AI host (Claude Code, Claude Desktop, Codex, Zed, …), and how each of the eleven tools is meant to be used.

## What it does

The Localize API surface is large — currencies, languages, scripts, territories, calendars, numbers, dates, times, intervals, durations, units, lists, messages, collation, locale displays, plural rules. An AI agent that wants to use Localize correctly normally has to grep its way through the source to figure out which function it needs, which options that function takes, and which atom form is expected.

This MCP server replaces all of that grepping with eleven typed tool calls backed by BEAM introspection of the loaded Localize modules. After a session has the server attached, an agent's typical flow becomes:

> "Format 1234 as USD in German" → `localize_search("format currency")` → `localize_options("Localize.Number", "to_string", 2)` → `localize_invoke("Localize.Number.to_string/2", [1234, [format: :currency, currency: :USD, locale: :de]])`

— three calls, no source-file reads.

## Installing

The server runs from an Elixir project that declares the dependency, so the agent sees exactly the Localize version your project pins. Add to your project's `mix.exs`:

```elixir
def deps do
  [
    {:localize_mcp, "~> 0.3", only: :dev}
  ]
end
```

Then `mix deps.get && mix compile`. The server is invoked via `mix localize_mcp` from inside that project's directory: it speaks MCP over stdio, with JSON-RPC frames on stdin/stdout and all logging on stderr. Compile before wiring a host — a cold compile triggered by the host would print compiler output on the protocol channel.

## Wiring into an AI host

The [Host configuration guide](https://hexdocs.pm/localize_mcp/host_configuration.html) has copy-paste configuration for Claude Code, Claude Desktop, Codex CLI, ChatGPT, and Zed. The quickest start, for Claude Code, run inside the project directory:

```sh
claude mcp add localize -- mix localize_mcp
```

Hosts launched from the desktop (Claude Desktop, Zed) need two things the guide covers in detail: a `cd` into the project (they have no per-project working directory) and a login shell so `mix` resolves through your version manager — the `command` shape for those hosts is `sh -lc "cd /path/to/project && mix localize_mcp"`.

## Verifying

Three-step smoke test inside any chat with the host:

1. *"Use `localize_search` to find functions that format currencies."* — should return a ranked list of currency-formatting functions such as `Localize.Currency.currency_format_from_locale/1` and `Localize.Number.Formatter` entries.
2. *"Use `localize_doc` on `Localize.Number.to_string` arity 2."* — should return the function's full `@doc` and `@spec`.
3. *"Use `localize_invoke` to format 1234 as USD with `Localize.Number.to_string/2`."* — should return `{:ok, "$1,234.00"}` encoded via the term grammar.

If step 1 fails, the server isn't being launched. Check the host's MCP diagnostics (`claude mcp list` for Claude Code; `~/Library/Logs/Claude/mcp*.log` for Claude Desktop on macOS). The most common failures are `mix` not resolving on the host's PATH and the project not being compiled yet.

## The eleven tools

### Discovery (use these first when you don't know the API)

**`localize_search`** — keyword search across modules, functions, and docs.

```json
{ "query": "format currency", "kind": "function", "limit": 5 }
```

Returns ranked matches with one-line summaries. `kind` is optional; useful values: `"module"`, `"function"`, `"type"`, `"callback"`.

**`localize_browse`** — list every module in a documentation group.

```json
{ "group": "Numbers" }
```

Known groups: `Localize` (the top-level module), `Protocols`, `Numbers`, `Dates and Times`, `Locale`, `Language Tag`, `Calendars`, `Currencies`, `Languages`, `Territories`, `Scripts`, `Units of Measure`, `Messages`, `Gettext`, `Lists`, `Collation`, `NIF`, `Exceptions`, `Web` (when `localize_web` is loaded), `Ecto` (when `localize_sql` is loaded).

### Documentation

**`localize_doc`** — full `@doc` + `@spec` for a module or function.

```json
{ "module": "Localize.Number", "function": "to_string", "arity": 2 }
```

With only `module`, returns the moduledoc plus a one-line summary of every public function. With `function` + `arity`, returns the per-function doc, signature, spec, and `:since` / `:deprecated` metadata.

**`localize_examples`** — curated example snippets keyed by capability.

```json
{ "capability": "format_number" }
```

Two families of capabilities:

* **Per-domain formatting**: `format_number`, `format_date`, `format_time`, `format_datetime`, `format_currency`, `format_unit`, `format_duration`, `format_interval`, `format_message`, `format_list`, `collate`, `parse_locale`, `parse_currency`, `parse_number`. Each entry typically has a `title`, a literal `code` snippet, and the `expected_output`.

* **Translation patterns**: `translate` (overview + pointers), `translate_setup` (Gettext backend, `~t` opt-in, PO file layout), `translate_headless` (no Phoenix — modules, CLIs, libraries), `translate_phoenix` (MVC controllers, HEEx templates, locale-detection plug, markup component, localized routes), `translate_liveview` (`on_mount` locale, locale switcher, pluralisation, PubSub-driven re-render). Entries may include `prose` (markdown explanation), `filename` (target file path for setup snippets), `code`, and `expected_output` — any field that doesn't apply is omitted.

When an agent says "help me set up translations", the right opener is `localize_examples capability=translate` — it returns an orientation document plus pointers to the framework-specific capability.

### Schema / contracts

**`localize_options`** — accepted options for a formatter function.

```json
{ "module": "Localize.Number", "function": "to_string", "arity": 2 }
```

Returns each accepted option with its type, allowed values (where the option is a closed atom set), default, and description. Use this *before* calling a function with options so you don't have to guess key names.

**`localize_atoms`** — closed atom collections.

```json
{ "collection": "currencies" }
```

Known collections: `locales`, `calendars`, `currencies`, `languages`, `scripts`, `territories`, `number_systems`, `measurement_systems`, `units`, `unit_categories`, `unit_usages`, `plural_categories`. Returns the canonical atom form (`:USD`, not `:usd`; `:"en-AU"`, not `:en_au`) so agents stop guessing case and separator.

**`localize_errors`** — every `Localize.*Error` exception module with its struct fields and (where the module adopts the `Localize.Exception` behaviour) the exhaustive list of documented `:reason` atoms.

```json
{ "module": "Localize.FormatError" }
```

Without `module`, returns every Localize error type. Use this when writing structured error handling — you'll see exactly what `:reason` values the caller can match.

### Resolution

**`localize_resolve_locale`** — show every stage Localize takes to canonicalise a locale input.

```json
{ "input": "en-AU" }
```

Returns parse result, validate result (with the tag's `matched_locale_id`, the configured locale whose data serves the request, and its `resolved_locale_id`, the CLDR locale the request resolves to), `matched_locale_id`, parent chain, `:supported_locales` membership, and whether the atom is interned at runtime. This is the single highest-value tool when you're not sure if `"en_au"` / `"en-AU"` / `:"en-AU"` is the right form.

**`localize_validate`** — kind-aware binary-input validator.

```json
{ "kind": "currency", "value": "USD" }
```

Returns `{kind, input, valid?, canonical, error?}`. Kinds: `currency`, `calendar`, `territory`, `script`, `number_system`, `language`, `locale`.

### Live invocation

**`localize_invoke`** — execute an allowlisted MFA.

```json
{
  "mfa": "Localize.Number.to_string/2",
  "args": [
    1234,
    { "$keyword": [
      ["format", { "$atom": "currency" }],
      ["currency", { "$atom": "USD" }],
      ["locale", { "$atom": "de" }]
    ] }
  ]
}
```

The allowlist is enumerated in `priv/mcp/invocable.exs` — read-only functions covering formatting, parsing, validation, and display-name lookups. Anything not allowlisted returns `not_invokable`. Each call runs in a `Task.async/1` with a 5 second timeout and a 64 MB heap cap.

**`localize_term_grammar`** — the JSON ↔ Elixir term grammar used by `localize_invoke`.

```json
{}
```

Returns the full reference: pass-through types, tagged forms (`$atom`, `$date`, `$time`, `$datetime`, `$naive_datetime`, `$decimal`, `$tuple`, `$keyword`, `$struct`), and the 16 KB input cap. Call this once per session if you need to encode atoms, dates, decimals, tuples, keyword lists, or structs as arguments.

## Translating messages

The MCP server has first-class support for surfacing Localize's translation pipeline — the `~t` sigil from `Localize.Message.Sigils`, the `Localize.Gettext.Interpolation` backend module, and the `Localize.HTML.Message` Phoenix component. An agent's typical translation-setup flow is three tool calls:

1. **`localize_examples capability=translate`** — orientation. Returns the overview plus pointers to the framework-specific capability.
2. **`localize_examples capability=translate_setup`** — five-step setup. mix.exs deps, Gettext backend module, PO directory layout, opting modules in to `~t`, setting the per-process locale.
3. **`localize_examples capability=translate_phoenix`** (or `translate_liveview`, or `translate_headless`) — framework-specific patterns. Locale-detection plug, on_mount callback, locale switcher, markup-aware rendering.

The underlying API the agent's code lands on:

| Surface | Use it for |
|---|---|
| `~t"Hello, #{name}!"` | The default. Compile-time MF2 + Gettext lookup with auto-derived bindings. |
| `~M"..."` | A static MF2 message that should *not* be translated — seed data, fixtures, format strings. |
| `Localize.Message.format/3` | Runtime msgid (loaded from DB / CMS / computed). Bypasses Gettext lookup. |
| `Localize.HTML.Message` | Phoenix component. Renders MF2 with markup tags (`{#bold}…{/bold}`, `{#link href=|/x|}…{/link}`) as HEEx. |
| `Localize.Plug.PutLocale` | Phoenix request-locale detection from query, path, session, Accept-Language, cookie, host TLD. |
| `Localize.Plug` (`on_mount` callback) | LiveView locale propagation from session into the LV process. |
| `Localize.Routes` | Compile-time path-segment translation (Gettext-driven). |
| `Localize.HTML.Locale.select/3` | A `<select>` for the locale switcher, with display-name-localised options. |

The agent doesn't need to know these names up-front — the `translate_*` example capabilities walk through each one in context.

## Optional integrations

The server detects `Calendrical`, `localize_web`, and `localize_sql` at boot from their application specs. When present:

* **Calendrical** surfaces `Calendrical.*` modules in `localize_search` / `localize_browse`, and accepts Calendrical date types in `localize_invoke` arguments.
* **localize_web** adds a new `"Web"` group to `localize_browse`, surfaces the Phoenix / Plug helpers in `localize_search`, and (in a later release) extends the invocation allowlist to read-only request-locale helpers.
* **localize_sql** adds a new `"Ecto"` group to `localize_browse` and surfaces the `Localize.Ecto.*` query macros and migration helpers for PostgreSQL ICU collation in `localize_search`.

To pin them, declare in your project's `mix.exs`:

```elixir
def deps do
  [
    {:localize_mcp, "~> 0.3", only: :dev},
    {:calendrical, "~> 2.6", only: :dev, optional: true},
    {:localize_web, "~> 1.7", only: :dev, optional: true},
    {:localize_sql, "~> 2.1"}
  ]
end
```

(`localize_sql` is not `only: :dev` — its query macros are part of your application code.)

The server runs identically with neither, either, or both present.

## Troubleshooting

**The host doesn't list any `localize_*` tools.** The server isn't being launched. Check the MCP log for spawn errors. The most common causes are `mix` not resolving on the host's PATH (use `sh -lc` so a login shell activates your version manager) and the wrong project directory in the `cd`.

**`localize_invoke` returns `not_invokable` for a function I know exists.** The MFA isn't on the allowlist in `priv/mcp/invocable.exs`. The allowlist is deliberately read-only; mutating helpers, NIF entry points, and Mix tasks are excluded. File an issue (or a PR) if the function should be invokable.

**`localize_invoke` returns `{"error": {"kind": "exception", "module": "ArgumentError", "message": "not an already existing atom"}}`.** The agent passed an atom via the term grammar (`{"$atom": "foo"}`) but `:foo` isn't interned at runtime. Localize's atom-DOS hardening refuses to grow the atom table on caller input. Use the canonical form returned by `localize_validate` or `localize_atoms`.

**Tools work but answers feel stale.** The server's index is built once at boot. If you've hot-loaded a new Localize version into the running BEAM (unusual), restart the host to rebuild the index. For normal use this never matters — the agent restarts the server every session.

**The server seems slow.** The first tool call after boot pays for `Code.fetch_docs/1` over every Localize module; that's typically under 100 ms. Subsequent calls hit `:persistent_term` and complete in under 1 ms. If you're seeing higher numbers, check that `LocalizeMcp.Index` started cleanly (the supervisor log line says "Started Localize MCP" at info level).

## Reading further

* [Host configuration guide](https://hexdocs.pm/localize_mcp/host_configuration.html) — focused reference for each AI host's config schema.
* `priv/mcp/invocable.exs` — the full allowlist of invokable MFAs.
* `priv/mcp/examples/` — the curated example library, one file per capability.
* `priv/mcp/options/` — the per-module options metadata. Currently `Localize.Number` is curated; more modules are added each release.
