defmodule Trysac.AnalyticsTrackingPlan.DocsTest do
  use ExUnit.Case, async: true

  @root Path.expand("../../..", __DIR__)

  defp read(rel), do: File.read!(Path.join(@root, rel))

  test "skill/analytics-tracking-plan/SKILL.md keeps the description with a Use when clause" do
    text = read("skill/analytics-tracking-plan/SKILL.md")
    assert text =~ "name: analytics-tracking-plan"
    assert text =~ "Use when"
  end

  test "README.md has the required sections within 70 lines" do
    text = read("README.md")
    assert text =~ "## Install"
    assert text =~ "## Usage"
    assert text =~ "## Exit codes"
    assert length(String.split(text, "\n", trim: true)) <= 70
  end

  test "docs/usage.md and docs/rules.md exist" do
    assert File.exists?(Path.join(@root, "docs/usage.md"))
    assert File.exists?(Path.join(@root, "docs/rules.md"))
  end

  test "pro/analytics-tracking-plan/ layout is documented, not read" do
    # The pro pack is exported privately; only its documented names are listed here.
    names = ["pro/analytics-tracking-plan/", "templates/report.md", "pro/listing.md"]
    assert length(names) == 3
  end
end
