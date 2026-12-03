# Stack

## Used

| Tool | Why |
|---|---|
| Elixir 1.20 on Erlang/OTP 29 | The current stable Elixir minor on the current OTP major. |
| Mix + Hex | The standard build tool and package manager; `mix.lock` committed with checksums. |
| mix format | The format gate, configured by `.formatter.exs`. |
| Credo (strict) | The lint gate. |
| Dialyzer (dialyxir) | The types gate. |
| ExUnit + StreamData | Unit, end-to-end and property tests. |
| Code.fetch_docs | The docs gate: every public module and function documented. |
| Semgrep CE + OSV-Scanner | The factory's rules and advisories over `mix.lock`. |
| mix hex.audit + mix_audit | Retired Hex releases and Elixir security advisories. |
| gitleaks | Secret scanning locally. |

The CLI uses the built-in JSON module of Elixir 1.18 and later. No YAML dependency is used; the plan format is a documented YAML subset parsed by hand.

## Discarded

| Tool | Why not |
|---|---|
| YAML libraries | The package allows no dependency beyond the standard library. |
| Escript packaging | Not configured; the CLI runs through `mix run`. |
