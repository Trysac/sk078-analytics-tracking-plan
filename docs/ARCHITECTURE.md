# Architecture

## Purpose

The Hex package `trysac_analytics_tracking_plan` is a small, dependency-free Elixir library. It parses a tracking plan written in a documented YAML subset, scans source files for analytics calls by a line-based heuristic, and audits the calls against the plan.

## Shape

```text
caller code --> Trysac.AnalyticsTrackingPlan (lib/trysac/analytics_tracking_plan.ex)
                    |
                    +-- Trysac.AnalyticsTrackingPlan.* (lib/trysac/analytics_tracking_plan/)
                          +-- Plan, Scanner, Audit, Text, Error, CLI modules
                          +-- modules of pure functions; no processes, no global state
```

- **Public API**: the modules under `lib/` with a `@moduledoc` and their public functions.
- **Errors**: invalid input returns `{:error, %Error{code: ...}}`; `Text.normalize/1` raises `BlankInputError` on blank input.
- **Side effects**: the library reads plan and source files only through the CLI and `Plan.load/1` and `Scanner.scan_dir/1`; it does not write files, make network calls or read environment variables.

## Quality contract

`scripts/check.exs` is the single definition of the gates. See [TESTING.md](TESTING.md).

## Decisions

Architecture decisions are recorded in [decisions/](decisions/) as numbered ADRs.
