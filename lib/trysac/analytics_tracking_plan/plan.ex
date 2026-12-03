defmodule Trysac.AnalyticsTrackingPlan.Plan do
  @moduledoc "Parses and validates the tracking plan, a documented YAML subset (see docs/usage.md)."

  alias Trysac.AnalyticsTrackingPlan.Error

  @max_bytes 1_000_000
  @types ~w(string number integer boolean array object)
  @conventions ~w(object_action snake_case)

  @type property :: %{
          name: String.t() | nil,
          type: String.t(),
          required: boolean(),
          pii: boolean(),
          line: pos_integer()
        }
  @type event :: %{
          name: String.t() | nil,
          owner: String.t() | nil,
          line: pos_integer(),
          properties: [property()]
        }
  @type t :: %{version: String.t() | nil, convention: String.t(), events: [event()]}

  @doc "Returns a starter plan document."
  @spec template() :: String.t()
  def template do
    ~S"""
    version: 1
    convention: object_action
    events:
      - name: sign_up
        owner: growth
        properties:
          - name: plan
            type: string
            required: true
          - name: email
            type: string
            pii: true
    """
  end

  @doc "Reads and parses a plan file, enforcing a size limit."
  @spec load(Path.t()) :: {:ok, t()} | {:error, Error.t()}
  def load(path) do
    case File.stat(path) do
      {:ok, %File.Stat{size: size}} when size > @max_bytes -> too_large()
      {:ok, _stat} -> read(path)
      {:error, _reason} -> unreadable()
    end
  end

  defp read(path) do
    case File.read(path) do
      {:ok, text} -> parse(text)
      {:error, _reason} -> unreadable()
    end
  end

  defp unreadable, do: {:error, Error.new("plan_unreadable", "cannot read the plan file")}
  defp too_large, do: {:error, Error.new("plan_too_large", "plan exceeds #{@max_bytes} bytes")}

  @doc "Parses plan text. Returns an error with code invalid_plan on malformed input."
  @spec parse(String.t()) :: {:ok, t()} | {:error, Error.t()}
  def parse(text) when is_binary(text) do
    if byte_size(text) > @max_bytes, do: too_large(), else: do_parse(text)
  end

  defp do_parse(text) do
    init = %{top: %{}, events: [], mode: :top, event_indent: nil, last: nil, prop_indent: nil}

    result =
      text
      |> String.split(~r/\r?\n/)
      |> Enum.with_index(1)
      |> Enum.reduce_while({:ok, init}, &step/2)

    case result do
      {:ok, st} -> {:ok, build(st)}
      {:error, _reason} = error -> error
    end
  end

  defp step({raw, n}, {:ok, st}) do
    with {:ok, text, indent} <- prepare(raw, n),
         {:ok, st2} <- apply_line(st, text, indent, n) do
      {:cont, {:ok, st2}}
    else
      :skip -> {:cont, {:ok, st}}
      {:error, _reason} = error -> {:halt, error}
    end
  end

  defp prepare(raw, n) do
    clean = String.replace(raw, ~r/(^|\s)#.*$/, "")
    trimmed = String.trim(clean)
    indent = byte_size(clean) - byte_size(String.trim_leading(clean))

    cond do
      trimmed == "" -> :skip
      String.contains?(binary_part(clean, 0, indent), "\t") -> fail(n, "tabs are not allowed for indentation")
      true -> {:ok, trimmed, indent}
    end
  end

  defp fail(n, message), do: {:error, Error.new("invalid_plan", "line #{n}: #{message}")}

  defp apply_line(st, text, indent, n) do
    cond do
      indent == 0 and text == "events:" ->
        {:ok, %{st | mode: :events}}

      indent == 0 ->
        top_key(st, text, n)

      st.mode != :events ->
        fail(n, "unexpected indentation")

      String.starts_with?(text, "- ") ->
        item(st, text |> binary_part(2, byte_size(text) - 2) |> String.trim_leading(), indent, n)

      true ->
        key_line(st, text, indent, n)
    end
  end

  defp split_kv(text, n) do
    case String.split(text, ":", parts: 2) do
      [key, value] -> {:ok, String.trim(key), strip_quotes(String.trim(value))}
      _other -> fail(n, "expected key: value")
    end
  end

  defp strip_quotes(<<q, rest::binary>> = value) when q in [?", ?'] do
    if String.ends_with?(rest, <<q>>), do: binary_part(rest, 0, byte_size(rest) - 1), else: value
  end

  defp strip_quotes(value), do: value

  defp top_key(st, text, n) do
    with {:ok, key, value} <- split_kv(text, n) do
      if key in ["version", "convention"] and value != "" do
        {:ok, %{st | top: Map.put(st.top, key, value), mode: :top}}
      else
        fail(n, "unknown or empty top-level key #{key}")
      end
    end
  end

  defp item(st, rest, indent, n) do
    event_indent = st.event_indent || indent
    st = %{st | event_indent: event_indent}

    cond do
      indent == event_indent -> new_event(st, rest, n)
      indent > event_indent and st.events != [] -> new_prop(st, rest, indent, n)
      true -> fail(n, "unexpected list item")
    end
  end

  defp new_event(st, rest, n) do
    event = %{name: nil, owner: nil, line: n, properties: []}

    with {:ok, key, value} <- split_kv(rest, n),
         {:ok, event} <- put_event(event, key, value, n) do
      {:ok, %{st | events: [event | st.events], last: :event}}
    end
  end

  defp new_prop(st, rest, indent, n) do
    prop = %{name: nil, type: "string", required: false, pii: false, line: n}
    [event | others] = st.events

    with {:ok, key, value} <- split_kv(rest, n),
         {:ok, prop} <- put_prop(prop, key, value, n) do
      event = %{event | properties: [prop | event.properties]}
      {:ok, %{st | events: [event | others], last: :prop, prop_indent: indent}}
    end
  end

  defp key_line(%{events: []}, _text, _indent, n), do: fail(n, "key outside an event")

  defp key_line(st, text, indent, n) do
    with {:ok, key, value} <- split_kv(text, n) do
      if st.last == :prop and indent > st.prop_indent do
        update_prop(st, key, value, n)
      else
        update_event(st, key, value, n)
      end
    end
  end

  defp update_prop(st, key, value, n) do
    [event | others] = st.events
    [prop | props] = event.properties

    with {:ok, prop} <- put_prop(prop, key, value, n) do
      {:ok, %{st | events: [%{event | properties: [prop | props]} | others]}}
    end
  end

  defp update_event(st, key, value, n) do
    [event | others] = st.events

    with {:ok, event} <- put_event(event, key, value, n) do
      {:ok, %{st | events: [event | others]}}
    end
  end

  defp put_event(event, key, value, n) do
    case key do
      "name" when value != "" -> {:ok, %{event | name: value}}
      "owner" -> {:ok, %{event | owner: value}}
      "description" -> {:ok, event}
      "properties" when value == "" -> {:ok, event}
      _other -> fail(n, "unknown event key #{String.slice(key, 0, 40)}")
    end
  end

  defp put_prop(prop, key, value, n) do
    case key do
      "name" when value != "" -> {:ok, %{prop | name: value}}
      "type" -> {:ok, %{prop | type: value}}
      "required" -> with {:ok, bool} <- to_bool(value, n), do: {:ok, %{prop | required: bool}}
      "pii" -> with {:ok, bool} <- to_bool(value, n), do: {:ok, %{prop | pii: bool}}
      "description" -> {:ok, prop}
      _other -> fail(n, "unknown property key #{String.slice(key, 0, 40)}")
    end
  end

  defp to_bool("true", _n), do: {:ok, true}
  defp to_bool("false", _n), do: {:ok, false}
  defp to_bool(_value, n), do: fail(n, "expected true or false")

  defp build(st) do
    events =
      st.events
      |> Enum.reverse()
      |> Enum.map(fn event -> %{event | properties: Enum.reverse(event.properties)} end)

    %{
      version: st.top["version"],
      convention: Map.get(st.top, "convention", "object_action"),
      events: events
    }
  end

  @doc "Returns true when the event name follows the convention (unknown conventions fall back to object_action)."
  @spec valid_name?(String.t(), String.t()) :: boolean()
  def valid_name?("snake_case", name), do: Regex.match?(~r/\A[a-z][a-z0-9]*(?:_[a-z0-9]+)*\z/, name)
  def valid_name?(_convention, name), do: Regex.match?(~r/\A[a-z][a-z0-9]*(?:_[a-z0-9]+)+\z/, name)

  @doc "Returns the schema problems of a parsed plan, in a stable order. An empty list means valid."
  @spec validate(t()) :: [String.t()]
  def validate(plan) do
    version_issues(plan) ++ convention_issues(plan) ++ events_issues(plan)
  end

  defp version_issues(%{version: nil}), do: ["version is required"]
  defp version_issues(_plan), do: []

  defp convention_issues(%{convention: c}) when c in @conventions, do: []
  defp convention_issues(%{convention: c}), do: ["unknown convention #{String.slice(c, 0, 40)}"]

  defp events_issues(%{events: []}), do: ["plan declares no events"]

  defp events_issues(%{events: events, convention: convention}) do
    names = for %{name: name} <- events, name != nil, do: name

    Enum.flat_map(events, &event_issues(&1, convention)) ++
      Enum.map(duplicates(names), &"duplicate event #{&1}")
  end

  defp event_issues(%{name: nil, line: line}, _convention), do: ["line #{line}: event without a name"]

  defp event_issues(event, convention) do
    naming =
      if valid_name?(convention, event.name),
        do: [],
        else: ["event #{event.name} violates the #{convention} convention"]

    names = for %{name: name} <- event.properties, name != nil, do: name

    naming ++
      Enum.flat_map(event.properties, &property_issues(event.name, &1)) ++
      Enum.map(duplicates(names), &"duplicate property #{&1} in event #{event.name}")
  end

  defp property_issues(event, %{name: nil, line: line}),
    do: ["line #{line}: property of #{event} without a name"]

  defp property_issues(_event, %{type: type}) when type in @types, do: []

  defp property_issues(event, %{name: name, type: type}),
    do: ["property #{name} of #{event} has invalid type #{String.slice(type, 0, 40)}"]

  defp duplicates(names) do
    names
    |> Enum.frequencies()
    |> Enum.filter(fn {_name, count} -> count > 1 end)
    |> Enum.map(&elem(&1, 0))
    |> Enum.sort()
  end
end
