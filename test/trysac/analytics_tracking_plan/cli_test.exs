defmodule Trysac.AnalyticsTrackingPlan.CLITest do
  use ExUnit.Case, async: true

  alias Trysac.AnalyticsTrackingPlan.CLI

  @moduletag :tmp_dir

  @fixture Path.expand("../../fixtures/aligned", __DIR__)
  @plan "version: 1\nconvention: object_action\nevents:\n  - name: sign_up\n    properties:\n      - name: plan\n        type: string\n        required: true\n      - name: seats\n        type: number\n      - name: email\n        type: string\n        pii: true\n  - name: page_view\n"
  @ok ~s|track("sign_up", {plan: "pro", seats: 1, email: "x"})\ntrack("page_view")\n|

  @cases [
    {"SK078-R01", @ok <> ~s|track("ghost_event")\n|},
    {"SK078-R02", @ok <> ~s|track("SignUp")\n|},
    {"SK078-R03", @ok <> ~s|track("sign_up", {seats: 1})\n|},
    {"SK078-R04", @ok <> ~s|track("sign_up", {plan: 5})\n|},
    {"SK078-R05", ~s|track("sign_up", {plan: "pro"})\n|},
    {"SK078-R06", @ok <> ~s|track("page_view", {email: "x"})\n|}
  ]

  defp setup_files(dir, source) do
    File.mkdir_p!(Path.join(dir, "src"))
    plan = Path.join(dir, "plan.yaml")
    File.write!(plan, @plan)
    File.write!(Path.join([dir, "src", "app.ts"]), source)
    {plan, Path.join(dir, "src")}
  end

  defp rules(out), do: out |> JSON.decode!() |> Map.fetch!("findings") |> Enum.map(& &1["rule"])

  test "aligned fixture exits 0 with --format md and --format json" do
    plan = Path.join(@fixture, "tracking-plan.yaml")
    src = Path.join(@fixture, "src")
    assert {0, out, ""} = CLI.run(["audit", "--plan", plan, "--src", src])
    assert out =~ "No findings."
    assert {0, json, ""} = CLI.run(["audit", "--plan", plan, "--src", src, "--format", "json"])
    assert %{"total" => 0, "tool" => "trackplan"} = JSON.decode!(json)
  end

  for {rule, source} <- @cases do
    test "#{rule} fires on its positive case and not on the aligned source", %{tmp_dir: dir} do
      {plan, src} = setup_files(dir, unquote(source))
      assert {1, out, ""} = CLI.run(["audit", "--plan", plan, "--src", src, "--format", "json"])
      assert unquote(rule) in rules(out)
      File.write!(Path.join(src, "app.ts"), @ok)
      assert {0, out2, ""} = CLI.run(["audit", "--plan", plan, "--src", src, "--format", "json"])
      refute unquote(rule) in rules(out2)
    end
  end

  test "output is byte-identical across runs", %{tmp_dir: dir} do
    {plan, src} = setup_files(dir, @ok <> ~s|track("ghost_event")\ntrack("SignUp")\n|)
    args = ["audit", "--plan", plan, "--src", src, "--format", "md"]
    assert CLI.run(args) == CLI.run(args)
    assert {1, md, ""} = CLI.run(args)
    assert md =~ "| SK078-R01 | error | app.ts:3 |"
  end

  test "usage errors exit 2", %{tmp_dir: dir} do
    {plan, src} = setup_files(dir, @ok)

    argvs = [
      [],
      ["bogus"],
      ["audit"],
      ["audit", "--plan", plan],
      ["audit", "--plan", plan, "--src", src, "--format", "xml"],
      ["--nope"],
      ["audit", "--plan", Path.join(dir, "missing.yaml"), "--src", src],
      ["audit", "--plan", plan, "--src", Path.join(dir, "nope")],
      ["validate"]
    ]

    for argv <- argvs do
      assert {2, "", err} = CLI.run(argv)
      assert err =~ "error:"
    end
  end

  test "an invalid plan makes audit exit 2", %{tmp_dir: dir} do
    {plan, src} = setup_files(dir, @ok)
    File.write!(plan, "version: 1\nevents:\n  - name: SignUp\n")
    assert {2, "", err} = CLI.run(["audit", "--plan", plan, "--src", src])
    assert err =~ "plan is invalid"
  end

  test "validate exits 0 or 1", %{tmp_dir: dir} do
    {plan, _src} = setup_files(dir, @ok)
    assert {0, "Plan is valid.\n", ""} = CLI.run(["validate", "--plan", plan])
    assert {0, json, ""} = CLI.run(["validate", "--plan", plan, "--format", "json"])
    assert %{"valid" => true} = JSON.decode!(json)
    File.write!(plan, "events:\n  - name: SignUp\n")
    assert {1, md, ""} = CLI.run(["validate", "--plan", plan])
    assert md =~ "version is required"
  end

  test "init prints a plan that validates", %{tmp_dir: dir} do
    assert {0, text, ""} = CLI.run(["init"])
    plan = Path.join(dir, "p.yaml")
    File.write!(plan, text)
    assert {0, _out, ""} = CLI.run(["validate", "--plan", plan])
  end
end
