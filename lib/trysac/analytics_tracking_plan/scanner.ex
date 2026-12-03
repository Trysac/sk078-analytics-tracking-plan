defmodule Trysac.AnalyticsTrackingPlan.Scanner do
  @moduledoc "Finds track() and capture() calls in source text. Source is only read, never executed."

  alias Trysac.AnalyticsTrackingPlan.Error

  @max_file_bytes 1_000_000
  @max_files 10_000
  @max_depth 32
  @max_call_lines 20
  @extensions ~w(.ex .exs .ts .tsx .js .jsx .mjs .py .rb .go .java .kt .php .swift .dart .cs .rs .scala)
  @skip_dirs ~w(node_modules _build deps .git vendor)

  @type property :: %{name: String.t(), type: :string | :integer | :float | :boolean | :unknown}
  @type call :: %{
          event: String.t(),
          file: String.t(),
          line: pos_integer(),
          properties: [property()]
        }

  @doc "Scans a directory recursively in sorted order. Symlinks and vendored folders are skipped."
  @spec scan_dir(Path.t()) :: {:ok, [call()]} | {:error, Error.t()}
  def scan_dir(dir) do
    if File.dir?(dir) do
      files = walk(dir, "", 0)

      if length(files) > @max_files do
        {:error, Error.new("too_many_files", "more than #{@max_files} source files")}
      else
        read_all(files)
      end
    else
      {:error, Error.new("src_not_found", "source directory not found")}
    end
  end

  defp read_all(files) do
    result =
      Enum.reduce_while(files, {:ok, []}, fn {full, rel}, {:ok, acc} ->
        case read_file(full) do
          {:ok, text} -> {:cont, {:ok, [scan_source(text, rel) | acc]}}
          {:error, _reason} = error -> {:halt, error}
        end
      end)

    case result do
      {:ok, lists} -> {:ok, lists |> Enum.reverse() |> Enum.concat()}
      {:error, _reason} = error -> error
    end
  end

  defp read_file(path) do
    case File.stat(path) do
      {:ok, %File.Stat{size: size}} when size > @max_file_bytes ->
        {:error, Error.new("file_too_large", "a source file exceeds #{@max_file_bytes} bytes")}

      {:ok, _stat} ->
        case File.read(path) do
          {:ok, text} -> {:ok, text}
          {:error, _reason} -> unreadable()
        end

      {:error, _reason} ->
        unreadable()
    end
  end

  defp unreadable, do: {:error, Error.new("file_unreadable", "cannot read a source file")}

  defp walk(_dir, _rel, depth) when depth > @max_depth, do: []

  defp walk(dir, rel, depth) do
    case File.ls(dir) do
      {:ok, names} -> names |> Enum.sort() |> Enum.flat_map(&entry(dir, rel, &1, depth))
      {:error, _reason} -> []
    end
  end

  defp entry(dir, rel, name, depth) do
    full = Path.join(dir, name)
    relative = if rel == "", do: name, else: rel <> "/" <> name

    case File.lstat(full) do
      {:ok, %File.Stat{type: :directory}} when name not in @skip_dirs ->
        walk(full, relative, depth + 1)

      {:ok, %File.Stat{type: :regular}} ->
        if Path.extname(name) in @extensions, do: [{full, relative}], else: []

      _other ->
        []
    end
  end

  @doc "Extracts the tracking calls of one source text. Every call of a line is read; whole-line comments are skipped."
  @spec scan_source(String.t(), String.t()) :: [call()]
  def scan_source(text, file) when is_binary(text) do
    text |> String.split(~r/\r?\n/) |> collect(1, file, [])
  end

  defp collect([], _n, _file, acc), do: Enum.reverse(acc)

  defp collect([line | rest], n, file, acc) do
    calls = if comment_line?(line), do: [], else: line_calls(line, rest, n, file)
    collect(rest, n + 1, file, Enum.reverse(calls, acc))
  end

  defp comment_line?(line) do
    String.starts_with?(String.trim_leading(line), ["//", "#", "/*", "*"])
  end

  defp line_calls(line, rest, n, file) do
    matches = Regex.scan(call_regex(), line, return: :index)
    segments(matches, line, rest, n, file)
  end

  defp segments([], _line, _rest, _n, _file), do: []

  defp segments([[{start, len}, _quote, {es, el}] | more], line, rest, n, file) do
    event = binary_part(line, es, el)
    from = start + len

    full =
      case more do
        [[{next, _len} | _groups] | _later] ->
          binary_part(line, from, next - from)

        [] ->
          tail = binary_part(line, from, byte_size(line) - from)
          gather(tail, rest, 1 + paren_delta(tail), 0)
      end

    call = %{event: event, file: file, line: n, properties: properties(full)}
    [call | segments(more, line, rest, n, file)]
  end

  defp gather(text, [], _depth, _count), do: text
  defp gather(text, _rest, depth, _count) when depth <= 0, do: text
  defp gather(text, _rest, _depth, count) when count >= @max_call_lines, do: text

  defp gather(text, [line | rest], depth, count) do
    gather(text <> " " <> line, rest, depth + paren_delta(line), count + 1)
  end

  defp paren_delta(text) do
    length(:binary.matches(text, "(")) - length(:binary.matches(text, ")"))
  end

  defp call_regex, do: ~r/\b(?:track|capture)\s*\(\s*(["'])([^"']*)\1/

  defp prop_regex do
    ~r/["']?([A-Za-z_][A-Za-z0-9_]*)["']?\s*(?::(?!:)|=>|=(?!=))\s*("[^"]*"|'[^']*'|(?:true|false|True|False)\b|-?\d+(?:\.\d+)?\b|[^\s,)}\]]+)/
  end

  defp properties(text) do
    prop_regex()
    |> Regex.scan(text)
    |> Enum.map(fn [_match, name, value] -> %{name: name, type: infer(value)} end)
    |> Enum.uniq_by(& &1.name)
  end

  defp infer(value) do
    cond do
      String.starts_with?(value, ["\"", "'"]) -> :string
      value in ["true", "false", "True", "False"] -> :boolean
      Regex.match?(~r/\A-?\d+\z/, value) -> :integer
      Regex.match?(~r/\A-?\d+\.\d+\z/, value) -> :float
      true -> :unknown
    end
  end
end
