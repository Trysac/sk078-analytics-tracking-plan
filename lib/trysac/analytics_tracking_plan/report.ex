defmodule Trysac.AnalyticsTrackingPlan.Report do
  @moduledoc "Renders findings and plan issues as JSON or Markdown in a stable order."

  alias Trysac.AnalyticsTrackingPlan

  @type format :: :json | :md

  @doc "Renders audit findings."
  @spec render([AnalyticsTrackingPlan.Audit.finding()], format()) :: String.t()
  def render(findings, :json) do
    document = %{
      "tool" => "trackplan",
      "version" => AnalyticsTrackingPlan.version(),
      "total" => length(findings),
      "by_rule" => Enum.frequencies_by(findings, & &1.rule),
      "findings" => Enum.map(findings, &stringify/1)
    }

    JSON.encode!(document) <> "\n"
  end

  def render(findings, :md) do
    head = ["# Tracking plan audit", "", "Findings: #{length(findings)}", ""]
    body = if findings == [], do: ["No findings."], else: table(findings)
    Enum.join(head ++ body, "\n") <> "\n"
  end

  @doc "Renders the schema issues of a plan."
  @spec render_issues([String.t()], format()) :: String.t()
  def render_issues(issues, :json) do
    JSON.encode!(%{"valid" => issues == [], "issues" => issues}) <> "\n"
  end

  def render_issues([], :md), do: "Plan is valid.\n"

  def render_issues(issues, :md) do
    Enum.join(["# Plan issues", "" | Enum.map(issues, &"- #{escape(&1)}")], "\n") <> "\n"
  end

  defp stringify(f) do
    %{
      "rule" => f.rule,
      "severity" => f.severity,
      "file" => f.file,
      "line" => f.line,
      "message" => f.message
    }
  end

  defp table(findings) do
    ["| Rule | Severity | Location | Message |", "|---|---|---|---|" | Enum.map(findings, &row/1)]
  end

  defp row(f) do
    "| #{f.rule} | #{f.severity} | #{escape(f.file)}:#{f.line} | #{escape(f.message)} |"
  end

  defp escape(text) do
    text |> String.replace("|", "\\|") |> String.replace(~r/\s+/, " ")
  end
end
