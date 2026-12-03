defmodule Trysac.AnalyticsTrackingPlan.Audit do
  @moduledoc "Applies rules SK078-R01 to SK078-R06 to the calls found in code against a plan."

  alias Trysac.AnalyticsTrackingPlan.{Plan, Scanner}

  @type finding :: %{
          rule: String.t(),
          severity: String.t(),
          file: String.t(),
          line: non_neg_integer(),
          message: String.t()
        }

  @doc "Returns the findings, sorted by file, line, rule and message. plan_path locates R05 findings."
  @spec run(Plan.t(), [Scanner.call()], String.t()) :: [finding()]
  def run(plan, calls, plan_path) do
    planned = plan.events |> Enum.filter(& &1.name) |> Map.new(&{&1.name, &1})

    calls
    |> Enum.flat_map(&call_findings(&1, plan.convention, planned))
    |> Kernel.++(stale(plan, calls, plan_path))
    |> Enum.uniq()
    |> Enum.sort_by(&{&1.file, &1.line, &1.rule, &1.message})
  end

  defp stale(plan, calls, plan_path) do
    emitted = MapSet.new(calls, & &1.event)

    for event <- plan.events,
        event.name != nil,
        not MapSet.member?(emitted, event.name) do
      finding(
        "SK078-R05",
        "warning",
        plan_path,
        event.line,
        ~s|plan event "#{short(event.name)}" is never emitted in code|
      )
    end
  end

  defp call_findings(call, convention, planned) do
    event = Map.get(planned, call.event)

    unplanned(call, event) ++
      naming(call, convention) ++
      required(call, event) ++ types(call, event) ++ pii(call, event)
  end

  defp unplanned(call, nil) do
    [finding("SK078-R01", "error", call.file, call.line, ~s|event "#{short(call.event)}" is not in the tracking plan|)]
  end

  defp unplanned(_call, _event), do: []

  defp naming(call, convention) do
    if Plan.valid_name?(convention, call.event) do
      []
    else
      [
        finding(
          "SK078-R02",
          "error",
          call.file,
          call.line,
          ~s|event "#{short(call.event)}" does not follow the #{convention} convention|
        )
      ]
    end
  end

  defp required(_call, nil), do: []

  defp required(call, event) do
    present = MapSet.new(call.properties, & &1.name)

    for prop <- event.properties,
        prop.required,
        prop.name != nil,
        not MapSet.member?(present, prop.name) do
      finding(
        "SK078-R03",
        "error",
        call.file,
        call.line,
        ~s|event "#{short(call.event)}" is missing required property "#{short(prop.name)}"|
      )
    end
  end

  defp types(_call, nil), do: []

  defp types(call, event) do
    for cp <- call.properties,
        cp.type != :unknown,
        pp = Enum.find(event.properties, &(&1.name == cp.name)),
        not compatible?(pp.type, cp.type) do
      finding(
        "SK078-R04",
        "error",
        call.file,
        call.line,
        ~s|property "#{short(cp.name)}" of event "#{short(call.event)}" is #{cp.type} in code but the plan says #{pp.type}|
      )
    end
  end

  defp compatible?("string", :string), do: true
  defp compatible?("number", type) when type in [:integer, :float], do: true
  defp compatible?("integer", :integer), do: true
  defp compatible?("boolean", :boolean), do: true
  defp compatible?(_planned, _actual), do: false

  defp pii(call, event) do
    for cp <- call.properties,
        pii_name?(cp.name),
        not marked?(event, cp.name) do
      finding(
        "SK078-R06",
        "warning",
        call.file,
        call.line,
        ~s|property "#{short(cp.name)}" looks like personal data and is not marked pii: true in the plan|
      )
    end
  end

  defp marked?(nil, _name), do: false
  defp marked?(event, name), do: Enum.any?(event.properties, &(&1.name == name and &1.pii))

  defp pii_name?(name) do
    snake = ~r/([a-z0-9])([A-Z])/ |> Regex.replace(name, "\\1_\\2") |> String.downcase()

    Regex.match?(
      ~r/(?:\A|_)(?:email|phone|mobile|first_name|last_name|full_name|address|ssn|dob|birthdate|birthday|ip|ip_address|passport|password|credit_card|card_number)(?:\z|_)/,
      snake
    )
  end

  defp short(text), do: String.slice(text, 0, 80)

  defp finding(rule, severity, file, line, message) do
    %{rule: rule, severity: severity, file: file, line: line, message: message}
  end
end
