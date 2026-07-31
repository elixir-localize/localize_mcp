defmodule LocalizeMcp do
  @moduledoc """
  Top-level entry point for the Localize MCP server.

  The interesting code lives in `LocalizeMcp.Server` (Anubis-MCP server
  with tool handlers) and the per-tool modules under
  `LocalizeMcp.Tools.*`. This module exists primarily as the
  documented public surface and as a place to hang version / boot
  helpers.

  See `README.md` for installation instructions and the full tool
  surface, and `plans/mcp_server.md` in the `localize` repo for the
  design rationale.

  """

  @doc """
  Returns the package version.

  Pulled from the application spec rather than hard-coded so the
  value stays in sync with `mix.exs`.

  """
  @spec version() :: String.t()
  def version do
    Application.spec(:localize_mcp, :vsn) |> to_string()
  end

  @doc """
  Returns whether the optional `Calendrical` package is loaded.

  Used by the server to decide whether to expose Calendrical-specific
  modules in search / browse / atoms results.

  """
  @spec calendrical_loaded?() :: boolean()
  def calendrical_loaded?, do: package_loaded?(:calendrical)

  @doc """
  Returns whether the optional `localize_web` package is loaded.

  Used by the server to decide whether to expose the `Localize.*` web
  modules in search / browse / atoms results.

  """
  @spec localize_web_loaded?() :: boolean()
  def localize_web_loaded?, do: package_loaded?(:localize_web)

  @doc """
  Returns whether the optional `localize_sql` package is loaded.

  Used by the server to decide whether to expose `Localize.Ecto.*`
  modules in search / browse results. The package is `localize_sql`;
  the modules it defines live under the `Localize.Ecto` namespace.

  """
  @spec localize_sql_loaded?() :: boolean()
  def localize_sql_loaded?, do: package_loaded?(:localize_sql)

  # Detection reads the application spec rather than probing for a marker
  # module. That is the same list `LocalizeMcp.Index` indexes from, so a
  # package cannot report as loaded while contributing nothing, and
  # detection does not break when a package renames or drops a module.
  defp package_loaded?(app) do
    is_list(Application.spec(app, :modules))
  end
end
