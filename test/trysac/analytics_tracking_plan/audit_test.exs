defmodule Trysac.AnalyticsTrackingPlan.AuditTest do
  use ExUnit.Case, async: true

  alias Trysac.AnalyticsTrackingPlan.{Audit, Plan, Scanner}

  @plan "version: 1\nconvention: object_action\nevents:\n  - name: sign_up\n    properties:\n      - name: plan\n        type: string\n        required: true\n      - name: seats\n        type: number\n      - name: email\n        type: string\n        pii: true\n  - name: page_view\n"
  @ok ~s|track("sign_up", {plan: "pro", seats: 3, email: "x"})\ntrack("page_view")\n|

  defp audit(source) do
    {:ok, plan} = Plan.parse(@plan)
    Audit.run(plan, Scanner.scan_source(source, "app.ts"), "plan.yaml")
  end

  defp rules(source), do: source |> audit() |> Enum.map(& &1.rule)

  test "aligned plan and code have no findings" do
    assert audit(@ok) == []
  end

  test "R01 unplanned event" do
    assert "SK078-R01" in rules(@ok <> "track(\"ghost_event\")\n")
    refute "SK078-R01" in rules(@ok)
  end

  test "R02 naming convention" do
    assert "SK078-R02" in rules(@ok <> "track(\"SignUp\")\n")
    refute "SK078-R02" in rules(@ok <> "track(\"ghost_event\")\n")
  end

  test "R03 missing required property" do
    assert [%{rule: "SK078-R03", message: message}] = audit(~s|track("sign_up", {seats: 1})\ntrack("page_view")\n|)
    assert message =~ "plan"
    refute "SK078-R03" in rules(@ok)
  end

  test "R04 type mismatch, with unknown values and numbers tolerated" do
    assert "SK078-R04" in rules(@ok <> "track(\"sign_up\", {plan: 5})\n")
    assert "SK078-R04" in rules(@ok <> ~s|track("sign_up", {plan: "a", seats: "3"})\n|)
    refute "SK078-R04" in rules(@ok <> "track(\"sign_up\", {plan: variable, seats: 3.5})\n")
  end

  test "R05 plan event never emitted" do
    assert [%{rule: "SK078-R05", file: "plan.yaml", severity: "warning"}] =
             audit(~s|track("sign_up", {plan: "pro"})\n|)

    refute "SK078-R05" in rules(@ok)
  end

  test "R06 personal data property" do
    assert "SK078-R06" in rules(@ok <> ~s|track("page_view", {email: "x"})\n|)
    assert "SK078-R06" in rules(@ok <> ~s|track("page_view", {firstName: "x"})\n|)
    assert "SK078-R06" in rules(~s|track("ghost_event", {phone: "x"})\n|)
    refute "SK078-R06" in rules(@ok <> ~s|track("page_view", {zip: "x", plan_name: "y"})\n|)
    refute "SK078-R06" in rules(@ok)
  end

  test "findings are sorted and deduplicated" do
    findings = audit(~s|track("b_x")\ntrack("a_x")\n|)
    assert findings == Enum.sort_by(findings, &{&1.file, &1.line, &1.rule, &1.message})
    assert findings == Enum.uniq(findings)
  end
end
