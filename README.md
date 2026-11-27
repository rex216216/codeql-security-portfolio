# CodeQL Security Analysis Portfolio

Custom CodeQL queries and analysis workflows, covering Python and C/C++ security vulnerability detection with GitHub CodeQL.

![GitHub Security alerts from CodeQL CI](screenshots/github-security-alerts.png)

## Overview

This project demonstrates:

- **Setup and configuration** of CodeQL CLI and VS Code extension
- **Custom query development** — structural and taint-tracking queries for Python and C/C++
- **Query pack organization** — shared libraries, metadata, and query suites
- **Controlled testing** against vulnerable sample code in `src/`
- **CI/CD integration** — GitHub Actions running official and custom queries in parallel
- **Tool comparison study** — CodeQL vs Semgrep across five languages, in `sast-comparison/`

## Repository Structure

```
codeql/
├── my-custom-queries/     # Custom query packs (Python + C/C++)
│   ├── python/            # Python query pack
│   ├── cpp/               # C/C++ query pack
│   └── codeql-suites/     # Query suite definitions
├── src/                   # Sample vulnerable code for testing
│   ├── test.py            # Python command injection sample
│   └── test_C.c           # C buffer overflow + command injection sample
├── results/               # SARIF outputs for src/ (generated locally; see results/README.md)
├── sast-comparison/       # CodeQL vs Semgrep comparison study (5 languages)
│   ├── source-codes/      # Java, Node.js, Python, TypeScript, PHP samples
│   ├── results/           # Committed SARIF + Coverity-free result set
│   ├── scripts/           # run-scans.ps1 scanner runner + guide
│   ├── results.csv        # 55-row comparison matrix
│   ├── real_results.csv   # 74 normalized finding records
│   └── summary.md         # Full analysis report
├── screenshots/           # Result screenshots
├── report/                # Report (CodeQL.pptx, CodeQL.md)
└── .github/               # CI/CD configuration
```

> **Note on the two `results/` folders:** the top-level `results/` holds SARIF for
> `src/` only and its contents are gitignored (`results/*.sarif`). The
> `sast-comparison/results/` folder is committed scan output for the comparison
> study and is deliberately tracked.

## Quick Start

### 1. Install CodeQL

Download the [CodeQL CLI bundle](https://github.com/github/codeql-action/releases/latest) and install the [VS Code extension](https://marketplace.visualstudio.com/items?itemName=GitHub.vscode-codeql).

### 2. Install query pack dependencies

```bash
cd my-custom-queries/python && codeql pack install
cd ../cpp && codeql pack install
cd ../..
```

### 3. Analyze Python sample

```bash
codeql database create src/test-db --language=python --source-root=src --overwrite
codeql database analyze src/test-db --format=sarif-latest --output=results/custom-results.sarif my-custom-queries/python/
```

### 4. View results

Open `results/custom-results.sarif` in VS Code with the SARIF Viewer extension. See [results/README.md](results/README.md) for commands to generate all result files.

## Custom Queries

| Query | Language | Type | CWE | Severity |
| :--- | :--- | :--- | :--- | :--- |
| [catch_system.ql](my-custom-queries/python/catch_system.ql) | Python | Structural | CWE-078 | Error |
| [TaintCommandInjection.ql](my-custom-queries/python/TaintCommandInjection.ql) | Python | Taint-tracking | CWE-078 | Error |
| [find_strcpy.ql](my-custom-queries/cpp/find_strcpy.ql) | C/C++ | Structural | CWE-120 | Error |

See [my-custom-queries/README.md](my-custom-queries/README.md) for detailed usage instructions.

## Sample Code

**Python** ([`src/test.py`](src/test.py)) — command injection via `os.system(user_input)`:

```python
user_input = input("Enter a command: ")
os.system(user_input)  # CWE-078
```

**C** ([`src/test_C.c`](src/test_C.c)) — buffer overflow via `strcpy` and command injection via `system()`:

```c
strcpy(buffer, input);  // CWE-120
system(cmd);            // CWE-078
```

## Test Methodology

Each language was evaluated with three approaches on the sample code above:

| Test | Suite | Python findings | C/C++ findings |
| :--- | :--- | :--- | :--- |
| Default | `codeql/<lang>-queries` | 0 | 0 |
| Security-extended | `security-extended` suite | 0 | 2 (`strcpy`, `system`) |
| Custom queries | This repository | 1–2 (structural + taint) | 1 (`strcpy`) |

**Key takeaway:** Official suites are broad but not exhaustive. Custom queries fill gaps for project-specific dangerous APIs and can prove exploitability with taint tracking.

Full methodology and analysis are documented in [`report/CodeQL.pptx`](report/CodeQL.pptx).

## CI/CD

[![CodeQL Custom Queries](https://github.com/rex216216/codeql-security-portfolio/actions/workflows/codeql-custom.yml/badge.svg)](https://github.com/rex216216/codeql-security-portfolio/actions/workflows/codeql-custom.yml)

GitHub Actions runs **four parallel jobs** on every push, pull request, and weekly schedule (Mondays at 06:00 UTC):

- Python — official `security-extended` suite
- Python — custom query pack
- C/C++ — official `security-extended` suite
- C/C++ — custom query pack

Configuration: [`.github/workflows/codeql-custom.yml`](.github/workflows/codeql-custom.yml)

## Report

The full report is available at:

- [`report/CodeQL.pptx`](report/CodeQL.pptx) — presentation
- [`report/CodeQL.md`](report/CodeQL.md) — full technical report (GitHub-readable)

## Comparison Study: CodeQL vs Semgrep

The [`sast-comparison/`](sast-comparison/) folder is a separate study that runs
CodeQL and Semgrep against five intentionally vulnerable projects (Java, Node.js,
Python, TypeScript, PHP) and normalizes the results into a comparable dataset.

| Artifact | Contents |
|---|---|
| [`sast-comparison/summary.md`](sast-comparison/summary.md) | Full analysis: methodology, per-project findings, triage priorities |
| [`sast-comparison/results.csv`](sast-comparison/results.csv) | 55-row matrix — one row per project/vulnerability, one column per scanner |
| [`sast-comparison/real_results.csv`](sast-comparison/real_results.csv) | 74 detailed records with source path, rule ID, and review status |
| [`sast-comparison/scripts/`](sast-comparison/scripts/) | `run-scans.ps1` and its user guide |
| [`sast-comparison/source-codes/`](sast-comparison/source-codes/) | The five test projects |

Headline result: 209 raw SARIF detections collapse to 74 normalized records across
55 categories — 7 Critical, 42 High, 23 Medium, 2 Low.

**Scope isolation:** every CodeQL config under `.github/codeql/` sets
`paths-ignore: sast-comparison/**`, so the CI jobs analyze only `src/` and never
raise alerts against the deliberately vulnerable comparison samples.

## License

[MIT](LICENSE)
