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
├── results/               # SARIF outputs (generated locally; see results/README.md)
├── screenshots/           # Result screenshots
├── report/                # Report (CodeQL.pptx, CodeQL.md)
└── .github/               # CI/CD configuration
```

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

## License

[MIT](LICENSE)
