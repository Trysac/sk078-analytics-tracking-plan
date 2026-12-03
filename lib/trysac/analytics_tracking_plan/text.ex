defmodule Trysac.AnalyticsTrackingPlan.Text do
  @moduledoc """
  Text helpers of this library.
  """

  alias Trysac.AnalyticsTrackingPlan.BlankInputError

  @doc """
  Trims surrounding whitespace and lower-cases the ASCII letters of the text.

  Raises `Trysac.AnalyticsTrackingPlan.BlankInputError` when nothing is left after trimming, instead of
  returning an empty string.

  ## Examples

      iex> Trysac.AnalyticsTrackingPlan.Text.normalize("  Hello World ")
      "hello world"

  """
  @spec normalize(String.t()) :: String.t()
  def normalize(input) when is_binary(input) do
    case String.trim(input) do
      "" -> raise BlankInputError
      trimmed -> String.downcase(trimmed, :ascii)
    end
  end
end
