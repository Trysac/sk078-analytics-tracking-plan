---
name: analytics-tracking-plan
description: "Create a product analytics tracking plan (events, properties, naming convention) and audit source code against it: unknown events, naming drift, missing or mistyped properties. Use when defining product analytics events or auditing tracking calls in code."
metadata:
  version: "1.0.0"
---

# Analytics tracking plan (Lite)

## When to use

- The user asks to define events, a tracking plan or an event naming convention.
- Code contains `track()` or `capture()` calls with inconsistent names (SignUp, sign_up, signup).
- Dashboards show duplicated events.

## When NOT to use

- Personal data sent in event properties: review the logging and consent side with dpia-privacy-by-design.
- Configuring an analytics vendor or dashboards: the skill writes the plan and audits code, not vendor settings.
- Validating events that already reached the warehouse: the audit reads source code; check stored data with your analytics tool.
- dbt models built on the events: use dbt-sql-model-review.
- Turning a PRD into testable stories: use prd-acceptance-criteria-verifiable.

## Agent flow

1. Agree the convention with the user: snake_case `object_action` (for example `sign_up`, `invoice_paid`).
2. Write `tracking-plan.yaml` from the template below.
3. Run `sh scripts/audit-lite.sh tracking-plan.yaml src`. Output lines are `file:line: RULE message`; exit 0 clean, 1 findings, 2 usage error.
4. Fix out-of-plan events (R01) or rename those that break the convention (R02).
5. Update the plan and bump its `version`.
6. Write a short Markdown report of the findings fixed.

## Plan template

Keep events at two-space indentation so the script can read them.

```
version: 1
convention: object_action
events:
  - name: sign_up
    owner: growth
    properties:
      - name: plan
        type: string
        required: true
```

## Rules covered by the scripts

- R01: event in code is absent from the plan.
- R02: event name breaks the `object_action` snake_case convention.

See `references/convention.md` and `references/checklist.md`. The scripts only read files; they never send events or touch the network. Use on your own code only.
