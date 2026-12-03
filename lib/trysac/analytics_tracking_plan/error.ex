defmodule Trysac.AnalyticsTrackingPlan.Error do
  @moduledoc "Base error of the library. Every failure carries a stable machine-readable code."

  defexception [:code, :message]

  @type t :: %__MODULE__{code: String.t(), message: String.t()}

  @doc "Builds an error with a stable code and a message cut to 200 characters."
  @spec new(String.t(), String.t()) :: t()
  def new(code, message) when is_binary(code) and is_binary(message) do
    %__MODULE__{code: code, message: String.slice(message, 0, 200)}
  end
end
