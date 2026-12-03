# Testing

## Running

```sh
mix test                    # tests, doctests and property tests
elixir scripts/check.exs    # every gate
```

## Policy

- Every rule has at least one positive and one negative case, in unit tests and in end-to-end CLI tests.
- Tests assert returned values, raised exceptions and returned error tuples.
- Property tests use StreamData; `mix test --seed <n>` repeats a run exactly.
- Tests are deterministic and use `async: true` unless they touch the file system through `@moduletag :tmp_dir`.

## Test files

- `test/trysac/analytics_tracking_plan/audit_test.exs`: rules R01 to R06 and finding order and deduplication.
- `test/trysac/analytics_tracking_plan/cli_test.exs`: exit codes 0, 1 and 2, JSON and Markdown output, byte-identical output across runs, `init` output validating.
- `test/trysac/analytics_tracking_plan/plan_test.exs`: template parsing, comments and CRLF handling, malformed plans, size limit, `validate/1`, `load/1`, naming convention.
- `test/trysac/analytics_tracking_plan/scanner_test.exs`: call extraction, typed properties, multi-line calls, look-alikes, `scan_dir/1` ordering and skipped folders, scanner errors.
- `test/trysac/analytics_tracking_plan/scanner_properties_test.exs`: property tests for the scanner.
- `test/trysac/analytics_tracking_plan/text_test.exs` and `text_properties_test.exs`: normalization, blank input, idempotence and invariants.
- `test/trysac/analytics_tracking_plan/docs_test.exs`: checks the README sections and the presence of the Lite skill and documentation files.
- `test/fixtures/aligned/`: an aligned plan and source sample, inert data.

## Layout

Tests live in `test/`, mirroring `lib/`. Fixtures go in `test/fixtures/`.
