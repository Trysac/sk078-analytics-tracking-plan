# Hand-written plan parser and heuristic text scanner for the trackplan CLI

Status: accepted (generated, pending human review)

## Context

The factory forbids dependencies that are not listed, and none are allowed. The CLI must read a YAML plan and find track() and capture() calls in many languages without executing the code. The factory also owns mix.exs, so an escript cannot be configured.

## Decision

Parse a documented YAML subset by hand with a line-based state machine. Detect calls with regular expressions over source text, joining lines until the parentheses balance. Keep the rules pure functions over plain maps and emit JSON through the built-in JSON module. Expose the CLI as a module run through mix run, which reads no environment variables.

## Consequences

There are no third-party dependencies and output is deterministic. Plans cannot use full YAML features (anchors, flow style, multi-line scalars). Call detection is heuristic and misses dynamic names and spread properties, which docs/rules.md states. There is no standalone binary until a human adds a release configuration.
