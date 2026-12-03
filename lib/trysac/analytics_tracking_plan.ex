defmodule Trysac.AnalyticsTrackingPlan do
  @moduledoc """
  Create a product analytics tracking plan (events, properties, naming convention) and audit source code against it: unknown events, naming drift, missing or mistyped properties

  The entry point of the library: its public modules live under `Trysac.AnalyticsTrackingPlan`.
  """

  @doc """
  The library's version, read from the application specification (the release manager sets it in `mix.exs`).
  """
  @spec version() :: String.t()
  def version do
    :trysac_analytics_tracking_plan |> Application.spec(:vsn) |> to_string()
  end
end
