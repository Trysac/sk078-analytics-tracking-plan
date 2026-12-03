# analytics-tracking-plan

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![CI](https://github.com/Trysac/sk078-analytics-tracking-plan/actions/workflows/ci.yml/badge.svg)](https://github.com/Trysac/sk078-analytics-tracking-plan/actions/workflows/ci.yml)

Create a product analytics tracking plan (events, properties, naming convention) and audit source code against it: unknown events, naming drift, missing or mistyped properties

## Problem

Describe in two or three sentences the concrete problem this utility solves, who hits it, and what
they do today without it. Replace this paragraph when the first real feature lands.

## Install

```elixir
# mix.exs
def deps do
  [{:trysac_analytics_tracking_plan, "~> 0.1"}]
end
```

Until it is published on Hex, point the dependency at a release tag:
`{:trysac_analytics_tracking_plan, git: "https://github.com/Trysac/sk078-analytics-tracking-plan", tag: "v0.1.0"}`. Requires Elixir 1.20 or newer on
Erlang/OTP 29. No dependencies outside the Elixir standard library.

## Usage

```elixir
# normalize trims surrounding whitespace and lower-cases the text.
Trysac.AnalyticsTrackingPlan.Text.normalize("  Hello World ")
#=> "hello world"

# Blank input is rejected explicitly instead of returning an empty string.
Trysac.AnalyticsTrackingPlan.Text.normalize("   ")
#=> ** (Trysac.AnalyticsTrackingPlan.BlankInputError) input is blank
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md) and [decisions](docs/decisions/)
- [Testing](docs/TESTING.md) and [security](docs/SECURITY.md)
- [Project record](docs/PROJECT.md) and [stack](docs/STACK.md)
- [Changelog](CHANGELOG.md) and [contributing guide](CONTRIBUTING.md)

## License

[MIT](LICENSE) (c) 2026 Miguel Gomez
