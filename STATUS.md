# Status

**Status:** active, 2026-12-07

**Next release:** 0.3.0
**Blocked on:** localize ~> 1.12
**Blocked on:** calendrical ~> 2.6
**Blocked on:** localize_web ~> 1.7
**Blocked on:** localize_sql ~> 2.1

An MCP server that lets a coding agent discover and call Localize and its optional companions. Version 0.3.0 follows the Localize 1.12 rename of the language tag's `cldr_locale_id`; the three companions are optional, and are listed as blockers because the test suite and `mix.lock` resolve them.
