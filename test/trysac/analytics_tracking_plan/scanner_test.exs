defmodule Trysac.AnalyticsTrackingPlan.ScannerTest do
  use ExUnit.Case, async: true

  alias Trysac.AnalyticsTrackingPlan.{Error, Scanner}

  @moduletag :tmp_dir

  test "extracts event, line and typed properties" do
    src =
      ~s|x = 1\nanalytics.track('sign_up', {plan: "pro", seats: 3, ratio: 1.5, ok: true, "quoted": False, ref: some_var, n: 12abc})\n|

    assert [call] = Scanner.scan_source(src, "a.ts")
    assert call.event == "sign_up"
    assert call.line == 2
    assert call.file == "a.ts"

    assert call.properties == [
             %{name: "plan", type: :string},
             %{name: "seats", type: :integer},
             %{name: "ratio", type: :float},
             %{name: "ok", type: :boolean},
             %{name: "quoted", type: :boolean},
             %{name: "ref", type: :unknown},
             %{name: "n", type: :unknown}
           ]
  end

  test "reads multi-line calls and elixir keyword arguments" do
    src = ~s|track("sign_up", {\n  plan: "pro",\n})\nAnalytics.capture("a_b", plan: :pro, n: 2)\n|
    assert [first, second] = Scanner.scan_source(src, "f")
    assert first.properties == [%{name: "plan", type: :string}]
    assert second.properties == [%{name: "plan", type: :unknown}, %{name: "n", type: :integer}]
    assert second.line == 4
  end

  test "ignores look-alikes" do
    src = ~s|def track(name)\nretrack("a_b")\ntracker("a_b")\ntrack(name)\n|
    assert Scanner.scan_source(src, "f") == []
  end

  test "keeps an empty event name and every call of a line" do
    assert [%{event: ""}] = Scanner.scan_source("track(\"\")", "f")

    assert [%{event: "a_b"}, %{event: "c_d"}] =
             Scanner.scan_source(~s|track("a_b"); track("c_d")|, "f")

    assert Scanner.scan_source(~s|// track("a_b")|, "f") == []
  end

  test "scan_dir is sorted and skips vendored folders and other extensions", %{tmp_dir: dir} do
    File.mkdir_p!(Path.join(dir, "z"))
    File.mkdir_p!(Path.join(dir, "node_modules"))
    File.write!(Path.join(dir, "b.ts"), "track(\"b_one\")\n")
    File.write!(Path.join(dir, "a.ts"), "track(\"a_one\")\n")
    File.write!(Path.join([dir, "z", "c.py"]), "track(\"c_one\")\n")
    File.write!(Path.join([dir, "node_modules", "x.ts"]), "track(\"x_one\")\n")
    File.write!(Path.join(dir, "notes.md"), "track(\"m_one\")\n")
    assert {:ok, calls} = Scanner.scan_dir(dir)
    assert Enum.map(calls, & &1.file) == ["a.ts", "b.ts", "z/c.py"]
  end

  test "scan_dir errors", %{tmp_dir: dir} do
    assert {:error, %Error{code: "src_not_found"}} = Scanner.scan_dir(Path.join(dir, "nope"))
    File.write!(Path.join(dir, "big.ts"), String.duplicate("a", 1_000_001))
    assert {:error, %Error{code: "file_too_large"}} = Scanner.scan_dir(dir)
  end
end
