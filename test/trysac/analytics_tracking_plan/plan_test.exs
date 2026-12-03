defmodule Trysac.AnalyticsTrackingPlan.PlanTest do
  use ExUnit.Case, async: true

  alias Trysac.AnalyticsTrackingPlan.{Error, Plan}

  @moduletag :tmp_dir

  test "template parses and validates" do
    assert {:ok, plan} = Plan.parse(Plan.template())
    assert plan.version == "1"
    assert plan.convention == "object_action"
    assert [%{name: "sign_up", owner: "growth", properties: [first, email]}] = plan.events
    assert first.required
    assert email.pii
    assert Plan.validate(plan) == []
  end

  test "comments, quotes and CRLF are handled" do
    text =
      "# c\r\nversion: \"2\"\r\nconvention: snake_case # tail\r\nevents:\r\n  - name: 'signup'\r\n    description: x\r\n    properties:\r\n      - name: a\r\n        description: y\r\n        type: number\r\n    owner: me\r\n"

    assert {:ok, plan} = Plan.parse(text)
    assert plan.version == "2"
    assert plan.convention == "snake_case"

    assert [%{name: "signup", owner: "me", properties: [%{name: "a", type: "number"}]}] =
             plan.events
  end

  test "rejects malformed plans" do
    bad = [
      "\tversion: 1",
      "  version: 1",
      "version: 1\nother: 2",
      "version\n",
      "version: 1\nevents:\n  owner: x",
      "version: 1\nevents:\n  - name: a\n    flavor: b",
      "version: 1\nevents:\n  - name: a\n    properties:\n      - name: p\n        required: maybe",
      "version: 1\nevents:\n  - name: a\n    properties:\n      - name: p\n        pii: nope",
      "version: 1\nevents:\n  - name: a\n    properties: x",
      "version: 1\nevents:\n  - name: a\n    properties:\n      - name: p\n        color: red",
      "version: 1\nevents:\n  - name: a\n - name: b"
    ]

    for text <- bad do
      assert {:error, %Error{code: "invalid_plan"}} = Plan.parse(text)
    end
  end

  test "enforces the size limit" do
    assert {:error, %Error{code: "plan_too_large"}} = Plan.parse(String.duplicate("a", 1_000_001))
  end

  test "validate reports schema issues" do
    text =
      "convention: weird\nevents:\n  - owner: x\n  - name: SignUp\n  - name: SignUp\n  - name: ok_name\n    properties:\n      - name: q\n        type: bogus\n      - type: string\n      - name: p\n      - name: p\n"

    assert {:ok, plan} = Plan.parse(text)
    issues = Plan.validate(plan)

    for part <- [
          "version is required",
          "unknown convention",
          "without a name",
          "violates",
          "duplicate event",
          "invalid type",
          "duplicate property"
        ] do
      assert Enum.any?(issues, &(&1 =~ part)), part
    end

    assert Plan.validate(%{version: "1", convention: "object_action", events: []}) == [
             "plan declares no events"
           ]
  end

  test "load reads files and reports errors", %{tmp_dir: dir} do
    path = Path.join(dir, "plan.yaml")
    File.write!(path, Plan.template())
    assert {:ok, %{version: "1"}} = Plan.load(path)
    assert {:error, %Error{code: "plan_unreadable"}} = Plan.load(Path.join(dir, "missing.yaml"))
    assert {:error, %Error{code: "plan_unreadable"}} = Plan.load(dir)
    big = Path.join(dir, "big.yaml")
    File.write!(big, String.duplicate("a", 1_000_001))
    assert {:error, %Error{code: "plan_too_large"}} = Plan.load(big)
  end

  test "valid_name? follows the convention" do
    assert Plan.valid_name?("object_action", "sign_up")
    refute Plan.valid_name?("object_action", "signup")
    refute Plan.valid_name?("object_action", "SignUp")
    refute Plan.valid_name?("object_action", "sign-up")
    refute Plan.valid_name?("object_action", "sign_up\n")
    assert Plan.valid_name?("snake_case", "signup")
  end
end
