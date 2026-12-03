# Project record

## Objective

Give product teams a versioned tracking plan (events, properties, naming convention) and an automatic audit of source code against it, so that unknown events, naming drift, missing or mistyped properties and unmarked personal data are found before they reach dashboards.

## Scope

- In scope: the `trackplan` CLI with `init`, `validate` and `audit` commands, rules SK078-R01 to SK078-R06, JSON and Markdown output, exit codes 0, 1 and 2; the Lite skill with POSIX sh and awk scripts for R01 and R02; the PRO pack source files.
- Out of scope: integration with Segment or Amplitude, dashboards, legal consent management, sending events to any service.

## Timeline

| Date | Event |
|---|---|
| 2026 | Repository created from the factory utility template. |

## Effort metrics

Measured values only; a value that has not been measured stays "pending measurement".

| Metric | Value |
|---|---|
| Tokens (input / output) | 1223899 / 101155 |
| Hours (human) | pending measurement |
| Cost (USD) | 1.3555 |

## Factory run sk078 (measured from API usage)

| Date (UTC) | Phase | Model | Batch | Input | Output | Cache write | Cache read | Cost (USD) |
|---|---|---|---|---|---|---|---|---|
| 2026-12-03 | generation | claude-sonnet-5-5 | yes | 4387 | 70529 | 6615 | 0 | 0.3703 |
| 2026-12-03 | fix-1 | claude-sonnet-5-5 | no | 28 | 12014 | 55026 | 570277 | 0.5599 |
| 2026-12-03 | fix-2 | claude-sonnet-5-5 | no | 12 | 1432 | 9391 | 100340 | 0.0887 |
| 2026-12-03 | audit | claude-sonnet-5-5 | no | 16 | 5877 | 35188 | 213102 | 0.1681 |
| 2026-12-03 | fix-3 | claude-sonnet-5-5 | no | 24 | 7055 | 24864 | 316039 | 0.1644 |
| 2026-12-03 | docs | claude-haiku-5-5 | no | 19674 | 4248 | 0 | 0 | 0.0041 |

Total: $1.3555. Prices: Anthropic list prices. Providers serve the current version of each model id, so the date tells which version answered; versions, launch stages and price sources per line are in the factory's model register (docs/MODELS.md).
