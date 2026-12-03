defmodule Trysac.AnalyticsTrackingPlan.CLI do
  @moduledoc "The trackplan command line: init, validate and audit. Exit codes: 0 clean, 1 findings, 2 usage error."

  alias Trysac.AnalyticsTrackingPlan.{Audit, Error, Plan, Report, Scanner}

  @doc "Runs the command with System.argv() style arguments, prints the result and halts."
  @spec main([String.t()]) :: no_return()
  def main(argv) do
    {code, out, err} = run(argv)
    if out != "", do: IO.write(out)
    if err != "", do: IO.write(:stderr, err)
    System.halt(code)
  end

  @doc "Runs the command and returns {exit_code, stdout, stderr} without side effects besides reading files."
  @spec run([String.t()]) :: {0..2, String.t(), String.t()}
  def run(argv) do
    {opts, args, invalid} =
      OptionParser.parse(argv, strict: [plan: :string, src: :string, format: :string])

    with [] <- invalid,
         {:ok, format} <- format(opts) do
      dispatch(args, opts, format)
    else
      {:error, message} -> usage(message)
      _other -> usage("invalid option")
    end
  end

  defp format(opts) do
    case Keyword.get(opts, :format, "md") do
      "json" -> {:ok, :json}
      "md" -> {:ok, :md}
      _other -> {:error, "unknown format, use json or md"}
    end
  end

  defp dispatch(["init"], _opts, _format), do: {0, Plan.template(), ""}

  defp dispatch(["validate"], opts, format) do
    with {:ok, path} <- fetch(opts, :plan),
         {:ok, plan} <- Plan.load(path) do
      issues = Plan.validate(plan)
      {if(issues == [], do: 0, else: 1), Report.render_issues(issues, format), ""}
    else
      other -> failure(other)
    end
  end

  defp dispatch(["audit"], opts, format) do
    with {:ok, plan_path} <- fetch(opts, :plan),
         {:ok, src} <- fetch(opts, :src),
         {:ok, plan} <- Plan.load(plan_path),
         :ok <- check_plan(plan),
         {:ok, calls} <- Scanner.scan_dir(src) do
      findings = Audit.run(plan, calls, plan_path)
      {if(findings == [], do: 0, else: 1), Report.render(findings, format), ""}
    else
      other -> failure(other)
    end
  end

  defp dispatch(_args, _opts, _format), do: usage("expected a command: init, validate or audit")

  defp fetch(opts, key) do
    case Keyword.fetch(opts, key) do
      {:ok, value} -> {:ok, value}
      :error -> {:usage, "missing --#{key}"}
    end
  end

  defp check_plan(plan) do
    case Plan.validate(plan) do
      [] -> :ok
      [first | _rest] -> {:error, Error.new("invalid_plan", "plan is invalid: #{first}")}
    end
  end

  defp failure({:usage, message}), do: usage(message)
  defp failure({:error, %Error{message: message}}), do: {2, "", "error: #{message}\n"}

  defp usage(message) do
    text = """
    usage: trackplan init
           trackplan validate --plan FILE [--format json|md]
           trackplan audit --plan FILE --src DIR [--format json|md]
    """

    {2, "", "error: #{message}\n" <> text}
  end
end
