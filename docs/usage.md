# Usage

The CLI is `trackplan`, implemented by `Trysac.AnalyticsTrackingPlan.CLI`. Run it from the repository with Mix:

```
mix run -e 'Trysac.AnalyticsTrackingPlan.CLI.main(System.argv())' audit --plan tracking-plan.yaml --src src --format json
```

## Commands

| Command | Purpose |
|---|---|
| `init` | Print a starter `tracking-plan.yaml`. |
| `validate --plan FILE` | Check the plan against the schema below. |
| `audit --plan FILE --src DIR` | Compare the tracking calls in `DIR` with the plan. |

Flags: `--plan`, `--src`, and `--format json|md` (default `md`).

## Exit codes

- `0`: no findings.
- `1`: findings (or plan schema issues for `validate`).
- `2`: usage error, unreadable or malformed plan, missing directory, or a limit exceeded.

## Plan schema

The plan is a YAML subset: block mappings and lists with space indentation, `#` comments, optional quotes on values. Anchors, flow style and multi-line scalars are not supported.

```
version: 1                 # required
convention: object_action  # object_action (default) or snake_case
events:
  - name: sign_up          # required, unique, follows the convention
    owner: growth          # optional
    properties:
      - name: plan         # required, unique per event
        type: string       # string, number, integer, boolean, array, object
        required: true     # default false
        pii: false         # default false; true marks personal data
```

`object_action` is snake_case with at least two segments (`sign_up`). `snake_case` allows a single segment.

## What is scanned

Calls `track("name", ...)` and `capture('name', ...)` in `.ex .exs .ts .tsx .js .jsx .mjs .py .rb .go .java .kt .php .swift .dart .cs .rs .scala` files. Property keys are read from `key: value`, `"key": value`, `key => value` and `key = value` pairs inside the call (up to 20 lines until the parentheses close). Only the first call per line is read. Folders `node_modules`, `_build`, `deps`, `.git` and `vendor`, and symlinks, are skipped.

## Limits and errors

Plan and each source file: 1 000 000 bytes; 10 000 source files; folder depth 32. Errors carry a stable code: `invalid_plan`, `plan_too_large`, `plan_unreadable`, `src_not_found`, `too_many_files`, `file_too_large`, `file_unreadable`.

## Output

JSON has the keys `tool`, `version`, `total`, `by_rule` and `findings` (`rule`, `severity`, `file`, `line`, `message`). Findings are sorted by file, line, rule and message; file paths are relative to `--src`, and R05 points at the plan file. Output is deterministic; no network is used and no environment variable is read.
