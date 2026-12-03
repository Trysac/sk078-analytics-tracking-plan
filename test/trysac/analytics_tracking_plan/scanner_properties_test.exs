defmodule Trysac.AnalyticsTrackingPlan.ScannerPropertiesTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Trysac.AnalyticsTrackingPlan.Scanner

  property "scan_source never raises and reports valid lines" do
    check all text <- string(:printable, max_length: 200) do
      calls = Scanner.scan_source(text, "f.ts")
      assert Enum.all?(calls, &(&1.line >= 1))
    end
  end

  property "a plain event name is read back unchanged" do
    check all name <- string([?a..?z, ?_], min_length: 1, max_length: 20) do
      assert [%{event: ^name}] = Scanner.scan_source("track(\"#{name}\")", "f")
    end
  end
end
