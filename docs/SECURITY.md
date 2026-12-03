# Security notes

## Threat model

The Hex package `trysac_analytics_tracking_plan` is a pure library. The CLI reads a plan file and a source directory, and writes only to standard output and standard error. It never executes the analysed code, makes no network calls and reads no environment variables.

Defended:

- **Untrusted plan and source input**: plan files and source files larger than 1,000,000 bytes are rejected (`plan_too_large`, `file_too_large`); malformed plans return `invalid_plan`; the YAML subset is parsed by hand, with no evaluation.
- **Code execution**: analysed code is treated as inert text; the scanner matches patterns and never evaluates, compiles or loads it.
- **Atom exhaustion**: input strings are not converted to atoms.
- **Vendored folders**: `node_modules` is skipped during scanning.

Not defended:

- **Accuracy of detection**: call detection is a line and parenthesis based heuristic; calls split across unusual layouts, dynamic event names and aliased functions may be missed or misread.
- **Personal data**: R06 uses a name heuristic; it does not prove that a property holds personal data, and consent or legal compliance is out of scope.
- **Supply chain**: the package uses the standard library only; the factory gates run `mix hex.audit`, `mix deps.audit` and OSV-Scanner over `mix.lock`, and gitleaks scans for committed secrets.
- **Large directories**: no total size limit applies to a source tree, only to each file.

To report a vulnerability, see [SECURITY.md](../SECURITY.md).
