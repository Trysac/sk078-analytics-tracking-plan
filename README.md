# analytics-tracking-plan

Product analytics events drift over time: the same event appears as SignUp, sign_up and signup, properties change type without notice, and nobody owns them. This Elixir utility lets you write a tracking plan (events, properties, naming convention) and audit source code against it. It reports unknown events, naming drift, missing required properties, mistyped properties, planned events that are never emitted, and personal data properties that are not marked. It is deterministic, makes no network calls, reads no environment variables and never executes the analysed code.

## Install

Requires Elixir 1.20 or newer. Clone the repository and run `mix deps.get`, then define the command:

```
alias trackplan='mix run -e "Trysac.AnalyticsTrackingPlan.CLI.main(System.argv())"'
```

The free Lite skill (POSIX sh and awk, rules R01 and R02, no CLI needed) is in `skill/analytics-tracking-plan/`.

## Usage

```
trackplan init > tracking-plan.yaml
trackplan validate --plan tracking-plan.yaml
trackplan audit --plan tracking-plan.yaml --src src --format md
```

With `src/app.ts` calling `analytics.track("ghost_event")` on line 3 and a plan that lacks that event:

```
# Tracking plan audit

Findings: 1

| Rule | Severity | Location | Message |
|---|---|---|---|
| SK078-R01 | error | app.ts:3 | event "ghost_event" is not in the tracking plan |
```

Library API (module `Trysac.AnalyticsTrackingPlan`): `Plan.parse/1` and `Plan.load/1` return `{:ok, plan}` or `{:error, %Error{}}` with codes `invalid_plan`, `plan_too_large` and `plan_unreadable`; `Plan.validate/1` returns a list of issue strings; `Plan.template/0` returns a starter plan; `Scanner.scan_source/2` extracts calls; `Scanner.scan_dir/1` returns `{:error, %Error{}}` with codes `src_not_found` and `file_too_large`; `Audit.run/3` returns findings. `Text.normalize/1` raises `BlankInputError` on blank input. Limits: plan files and source files are capped at 1,000,000 bytes; scanning skips `node_modules` and files with other extensions.

Rules: R01 event not in plan, R02 name breaks the convention, R03 required property missing, R04 property type differs, R05 planned event never emitted, R06 personal data property not marked. Call detection is a line and parenthesis based heuristic. See `docs/rules.md` and `docs/usage.md`. Security limits are described in [docs/SECURITY.md](docs/SECURITY.md).

## Exit codes

| Code | Meaning |
|---|---|
| 0 | No findings |
| 1 | Findings |
| 2 | Usage error |
