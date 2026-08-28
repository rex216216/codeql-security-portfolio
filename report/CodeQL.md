# CodeQL Security Analysis — Technical Report

A hands-on evaluation of GitHub CodeQL covering environment setup, custom query development, controlled vulnerability testing, taint tracking, and CI/CD integration for Python and C/C++.

> **Related artifacts:** [Project README](../README.md) · [Custom queries](../my-custom-queries/) · [CI workflow](../.github/workflows/codeql-custom.yml) · [Slide deck (PPTX)](CodeQL.pptx)

---

## Table of Contents

- [Executive Summary](#executive-summary)
- [1. What is CodeQL?](#1-what-is-codeql)
- [2. Environment Setup](#2-environment-setup)
- [3. Core Concepts](#3-core-concepts)
- [4. Testing Methodology](#4-testing-methodology)
- [5. Advanced: Taint Tracking](#5-advanced-taint-tracking)
- [6. CI/CD Integration](#6-cicd-integration)
- [7. Enterprise Considerations](#7-enterprise-considerations)
- [8. Results](#8-results)
- [9. Scaling & Future Work](#9-scaling--future-work)
- [10. Key Takeaways](#10-key-takeaways)
- [11. References](#11-references)
- [Appendix A: Detailed Setup](#appendix-a-detailed-setup)
- [Appendix B: Cross-Language Query Reference](#appendix-b-cross-language-query-reference)

---

## Executive Summary

This project evaluates **GitHub CodeQL** as a static application security testing (SAST) tool and demonstrates how to extend it with custom queries.

| Deliverable | Description |
| :--- | :--- |
| Custom query packs | 3 queries (Python structural, Python taint-tracking, C/C++ structural) |
| Sample vulnerable code | `src/test.py`, `src/test_C.c` |
| Shared libraries | `CustomUtilities.qll`, `CppUtilities.qll` |
| CI/CD pipeline | 4 parallel GitHub Actions jobs (official + custom × 2 languages) |

**Headline findings:**

- Official **default** and **security-extended** suites both returned **0 findings** on the Python `os.system` test case.
- A **10-line custom query** detected the Python vulnerability immediately.
- The C/C++ **security-extended** suite found **2 issues** (`strcpy`, `system`); the custom query found **1** (`strcpy` only — by design).
- A **taint-tracking query** proved exploitability with a full data-flow path from `input()` to `os.system()`.

---

## 1. What is CodeQL?

[CodeQL](https://codeql.github.com/docs/) is a semantic code analysis engine developed by GitHub.

### Core philosophy: code as data

1. Source code is extracted into a **relational database**.
2. **Queries** written in QL run against that database.
3. Results are mapped back to exact locations in the source code.

### Key capabilities

- **Deep data flow analysis** — cross-function, cross-file
- **Control flow and type tracking**
- **Highly customizable** QL query language

### Common use cases

- Detecting security vulnerabilities (OWASP Top 10, CWE)
- Enforcing coding standards
- Security research and variant analysis

---

## 2. Environment Setup

CodeQL requires two components:

| Component | Role |
| :--- | :--- |
| **CodeQL CLI** | Creates databases, runs queries, produces SARIF/CSV reports |
| **Standard libraries & query packs** | Pre-built rules and QL libraries per language |

> Download the [**CodeQL Bundle**](https://github.com/github/codeql-cli-binaries/releases) (CLI + compatible libraries in one package). This is the official recommended approach.

### Quick verification

```bash
codeql --version
# Expected: CodeQL command-line toolchain release 2.26.0 (or later)
```

### VS Code extension

Install the [CodeQL extension](https://marketplace.visualstudio.com/items?itemName=GitHub.vscode-codeql) and point it to your CLI:

```json
{
  "codeQL.cli.executablePath": "C:\\codeql\\codeql.exe"
}
```

### First database (this repository)

```bash
codeql database create src/test-db --language=python --source-root=src --overwrite
codeql database analyze src/test-db --format=sarif-latest \
  --output=results/custom-results.sarif my-custom-queries/python/
```

See [Appendix A](#appendix-a-detailed-setup) for full installation steps.

---

## 3. Core Concepts

### 3.1 CodeQL database

A database is a relational representation of your codebase — AST, control flow, data flow, types, and source references.

```bash
codeql database create <path> --language=<lang> --source-root=<src> [--command="<build>"]
```

| Language | `--language` value |
| :--- | :--- |
| Python | `python` |
| C/C++ | `cpp` |
| Java/Kotlin | `java-kotlin` |
| JavaScript/TypeScript | `javascript-typescript` |
| Go | `go` |
| Ruby | `ruby` |
| C# | `csharp` |

Compiled languages require `--command` so CodeQL can observe the build.

### 3.2 Queries

A `.ql` file defines what to search for in the database:

```ql
/**
 * @id py/example
 * @name Example query
 * @kind problem
 * @problem.severity error
 */
import python

from Call c
where ...
select c, "message"
```

**Essential metadata:**

| Tag | Purpose | Example |
| :--- | :--- | :--- |
| `@id` | Unique rule identifier | `py/catch-system` |
| `@kind` | Query type | `problem`, `path-problem` |
| `@name` | Display name | `Detect os.system calls` |
| `@problem.severity` | Severity | `error`, `warning` |
| `@tags` | CWE / classification | `external/cwe/cwe-078` |

Run a query:

```bash
codeql database analyze <db> --format=sarif-latest --output=results.sarif \
  my-custom-queries/python/catch_system.ql
```

### 3.3 Libraries

`.qll` library files hold reusable predicates. In this project:

| Library | Pack | Used by |
| :--- | :--- | :--- |
| [`CustomUtilities.qll`](../my-custom-queries/python/CustomUtilities.qll) | Python | `catch_system.ql` |
| [`CppUtilities.qll`](../my-custom-queries/cpp/CppUtilities.qll) | C/C++ | `find_strcpy.ql` |

### 3.4 Query packs and suites

Query packs bundle queries, libraries, and dependencies via `qlpack.yml`. This repository uses **separate packs per language** (a CodeQL requirement):

- [`my-custom-queries/python/`](../my-custom-queries/python/) — `my-custom-queries-python`
- [`my-custom-queries/cpp/`](../my-custom-queries/cpp/) — `my-custom-queries-cpp`

**Built-in suite comparison:**

| Suite | Focus | Best for |
| :--- | :--- | :--- |
| **Default** | Very low false positives | Every PR in CI |
| **security-extended** | Broader coverage, more findings | Security audits, weekly scans |
| **security-and-quality** | Security + maintainability | Deep codebase reviews |

### 3.5 SARIF vs CSV

| Format | Includes | Best for |
| :--- | :--- | :--- |
| **CSV** | Flat table: rule, file, line | Spreadsheets |
| **SARIF** | Full metadata, CWE tags, data-flow paths | VS Code SARIF Viewer, GitHub Security tab |

Always prefer `--format=sarif-latest` for security analysis. Open `.sarif` files with the [SARIF Viewer](https://marketplace.visualstudio.com/items?itemName=MS-SarifVSCode.sarif-viewer) extension in VS Code.

---

## 4. Testing Methodology

### Objective

Evaluate CodeQL's detection capability against **known vulnerabilities** in controlled sample code, comparing official suites against custom queries.

### Test design

For each language:

1. **Baseline** — run the official default suite
2. **Extended** — run the security-extended suite
3. **Custom** — run this repository's custom queries
4. **Compare** — analyze differences

### Sample code

**Python** — [`src/test.py`](../src/test.py) (CWE-078 command injection):

```python
import os

def vulnerable_function():
    user_input = input("Enter a command: ")
    os.system(user_input)

if __name__ == "__main__":
    vulnerable_function()
```

**C/C++** — [`src/test_C.c`](../src/test_C.c) (CWE-120 + CWE-078):

```c
void vulnerable_function(char *input) {
    char buffer[10];
    strcpy(buffer, input);   // CWE-120
}
void command_injection(char *cmd) {
    system(cmd);             // CWE-078
}
```

### Python results

| Test | Command / suite | Findings |
| :--- | :--- | :--- |
| Default | `codeql/python-queries` | **0** |
| Security-extended | `python-security-extended.qls` | **0** |
| Custom structural | [`catch_system.ql`](../my-custom-queries/python/catch_system.ql) | **1** (`os.system` on line 5) |
| Custom taint | [`TaintCommandInjection.ql`](../my-custom-queries/python/TaintCommandInjection.ql) | **1** (full path from `input()`) |

```bash
codeql database analyze src/test-db --format=sarif-latest \
  --output=results/custom-results.sarif my-custom-queries/python/
```

**Analysis:** Neither official suite flags bare `os.system` calls in this test case. Custom rules fill the gap for project-specific dangerous APIs.

### C/C++ results

| Test | Command / suite | Findings |
| :--- | :--- | :--- |
| Default | `codeql/cpp-queries` | **0** |
| Security-extended | `cpp-security-extended.qls` | **2** (`strcpy` + `system`) |
| Custom | [`find_strcpy.ql`](../my-custom-queries/cpp/find_strcpy.ql) | **1** (`strcpy` only) |

```bash
codeql database create src/test_C-db --language=cpp \
  --command="gcc -c test_C.c" --source-root=src --overwrite
codeql database analyze src/test_C-db --format=sarif-latest \
  --output=results/c-custom-results.sarif my-custom-queries/cpp/
```

**Analysis:** The extended suite is broader. The custom query is intentionally narrow — it targets unsafe string copy functions only.

### Summary comparison

| Language | Default | Extended | Custom |
| :--- | :---: | :---: | :---: |
| Python | 0 | 0 | 1–2 |
| C/C++ | 0 | 2 | 1 |

**Conclusions:**

1. Default rules optimize for precision, not completeness.
2. Custom queries are small but highly targeted.
3. CLI and VS Code GUI produce consistent results.
4. The same methodology works across languages.

---

## 5. Advanced: Taint Tracking

### Why taint tracking?

Structural (AST) queries find dangerous **functions**. Taint queries prove dangerous **data** reaches them — reducing false positives and proving exploitability.

```python
user_input = input("Enter a command: ")  # Source: tainted
command = "echo " + user_input            # Still tainted
os.system(command)                        # Sink: dangerous if tainted
```

### Local vs global data flow

| | Local | Global |
| :--- | :--- | :--- |
| **Scope** | Single function | Entire program |
| **Speed** | Fast | Slower |
| **Use case** | Simple checks | Cross-function vulnerabilities |

### Implementation: `TaintCommandInjection.ql`

The taint query uses CodeQL's modern `DataFlow::ConfigSig` API:

| Component | Purpose |
| :--- | :--- |
| `API::builtin("input").getACall()` | Models `input()` as taint source via API graph |
| `SystemCommandExecution` | Semantic concept for `os.system`, `subprocess.run`, etc. |
| `.getCommand()` | Targets the command argument as the sink |
| `TaintTracking::Global` | Cross-function taint propagation |

**Result:** 1 finding with a 3-step data-flow path from `input()` → `os.system()` argument.

### AST vs taint comparison

| Method | How it works | Result on `test.py` |
| :--- | :--- | :--- |
| **AST / structural** | Match forbidden function calls | Found `os.system`, cannot prove exploitability |
| **Taint tracking** | Trace untrusted data to sink | 1 finding with full path proof |

---

## 6. CI/CD Integration

The custom query packs are integrated into a **GitHub Actions** pipeline that runs on every push, pull request, and weekly schedule.

**Workflow:** [`.github/workflows/codeql-custom.yml`](../.github/workflows/codeql-custom.yml)

### Parallel matrix architecture

Four isolated jobs run in parallel (`fail-fast: false`):

| Job | Language | Query set | Build mode |
| :--- | :--- | :--- | :--- |
| 1 | Python | Official `security-extended` | `none` |
| 2 | Python | Custom pack | `none` |
| 3 | C/C++ | Official `security-extended` | `manual` |
| 4 | C/C++ | Custom pack | `manual` |

### Triggers

```yaml
on:
  push:
    branches: [main, master]
  pull_request:
    branches: [main, master]
  schedule:
    - cron: '0 6 * * 1'   # Mondays at 06:00 UTC
```

### Permissions (least privilege)

```yaml
permissions:
  contents: read
  security-events: write
  actions: read
```

`security-events: write` uploads SARIF results to the GitHub Security tab.

### Configuration isolation

Separate config files prevent official and custom runs from interfering:

| Config file | Queries |
| :--- | :--- |
| [`codeql-config-python-official.yml`](../.github/codeql/codeql-config-python-official.yml) | `security-extended` |
| [`codeql-config-python.yml`](../.github/codeql/codeql-config-python.yml) | `./my-custom-queries/python` |
| [`codeql-config-cpp-official.yml`](../.github/codeql/codeql-config-cpp-official.yml) | `security-extended` |
| [`codeql-config-cpp.yml`](../.github/codeql/codeql-config-cpp.yml) | `./my-custom-queries/cpp` |

### Category tagging

Each job sets a unique `category` (e.g. `/language:python/queries:custom`) so alerts from different runs do not overwrite each other in the GitHub Security UI.

### CWE badges for custom queries

Official queries display CWE and severity badges automatically. Custom queries need explicit metadata:

```ql
 * @tags security
 *       external/cwe/cwe-078
 * @security-severity 9.8
```

Without `@tags`, GitHub shows a generic "Error" badge.

### Benefits of CI integration

| Benefit | Description |
| :--- | :--- |
| Shift-left security | Catch issues before merge |
| Automation | No manual scan steps |
| Visibility | Results in PR checks and Security tab |
| Consistency | Same rules on every commit |
| Enforcement | Branch protection can block merges on critical findings |

---

## 7. Enterprise Considerations

### Licensing

| Scope | Cost |
| :--- | :--- |
| Public / open-source repos | **Free** |
| Private / internal repos | Requires [**GitHub Advanced Security**](https://docs.github.com/en/get-started/learning-about-github/about-github-advanced-security) (GHAS) per active committer |

### Language limitations

CodeQL does not support every language (e.g. PHP). Teams can still unify results by:

1. Running a third-party SAST tool for unsupported languages
2. Exporting findings as **SARIF**
3. Uploading SARIF to GitHub Security for a single dashboard

### Official vs custom queries in production

| Approach | When to use |
| :--- | :--- |
| Default suite | Fast PR checks, low noise |
| security-extended | Weekly/deep scans |
| Custom queries | Org-specific APIs, threat models, compliance rules |
| Taint queries | Prove exploitability, reduce triage time |

---

## 8. Results

### GitHub Security dashboard

The parallel CI pipeline aggregates official and custom findings into one view without overwriting alerts across runs.

![GitHub Security alerts from CodeQL CI](../screenshots/github-security-alerts.png)

### Custom query findings

| Query | Finding |
| :--- | :--- |
| `catch_system.ql` | `os.system` call in `test.py` |
| `TaintCommandInjection.ql` | Command injection path: `input()` → `os.system()` |
| `find_strcpy.ql` | `strcpy` call in `test_C.c` |

### Official suite findings (C/C++ extended)

On `test_C.c`, the security-extended suite additionally reports:

- **Unbounded write** — `strcpy` buffer overflow (CWE-120)
- **Uncontrolled process operation** — `system()` command injection (CWE-078)

Official alerts include contextual remediation advice, CWE mapping, and severity badges automatically.

> SARIF files can be regenerated locally — see [`results/README.md`](../results/README.md).

---

## 9. Scaling & Future Work

### Multi-Repository Variant Analysis (MRVA)

Write one `.ql` query and run it across thousands of repositories simultaneously to find variants of a newly discovered vulnerability.

### Data extensions (YAML)

Teams can declare taint sources and sinks in YAML instead of writing full QL — lowering the barrier for framework-specific rules.

### Possible extensions for this project

- Add query tests (`.qlref` expected results)
- Expand custom queries (SQL injection, path traversal)
- Add `@security-severity` to all custom query metadata
- Integrate dependency scanning alongside CodeQL

---

## 10. Key Takeaways

1. **Taint tracking beats pattern matching** — `DataFlow::ConfigSig` models precisely trace untrusted data from source to sink, proving exploitability.

2. **Official suites are not exhaustive** — default and extended rules missed the Python `os.system` case; custom queries closed the gap.

3. **Hybrid CI pipeline works** — four parallel jobs run Python and C/C++, official and custom queries, without blocking each other.

4. **Single security dashboard** — category tags merge official and custom findings in GitHub Security.

5. **Extensibility is CodeQL's strength** — focused custom rules complement broad official suites for defense in depth.

---

## 11. References

### Official documentation

- [CodeQL documentation](https://codeql.github.com/docs/)
- [CodeQL CLI releases](https://github.com/github/codeql-cli-binaries/releases)
- [Writing CodeQL queries](https://codeql.github.com/docs/writing-codeql-queries/)
- [CodeQL for Python](https://codeql.github.com/docs/codeql-language-guides/codeql-for-python/)
- [CodeQL for C/C++](https://codeql.github.com/docs/codeql-language-guides/codeql-for-cpp/)
- [SARIF support for code scanning](https://docs.github.com/en/code-security/code-scanning/integrating-with-code-scanning/sarif-support-for-code-scanning)
- [GitHub CodeQL Action](https://github.com/github/codeql-action)
- [About GitHub Advanced Security](https://docs.github.com/en/get-started/learning-about-github/about-github-advanced-security)

### Security standards

- [CWE-078: OS Command Injection](https://cwe.mitre.org/data/definitions/78.html)
- [CWE-120: Buffer Copy without Checking Size](https://cwe.mitre.org/data/definitions/120.html)
- [OWASP Top 10](https://owasp.org/www-project-top-ten/)

### This repository

- [Project README](../README.md)
- [Custom query packs](../my-custom-queries/)
- [GitHub repository](https://github.com/rex216216/codeql-security-portfolio)

---

## Appendix A: Detailed Setup

### Download and install

1. Go to [CodeQL CLI releases](https://github.com/github/codeql-cli-binaries/releases)
2. Download the bundle for your OS:

   | OS | File |
   | :--- | :--- |
   | Windows | `codeql-bundle-win64.tar.gz` |
   | macOS | `codeql-bundle-osx64.tar.gz` |
   | Linux | `codeql-bundle-linux64.tar.gz` |

3. Extract to a permanent location (e.g. `C:\codeql` or `/opt/codeql`)
4. Add to `PATH`:

   ```powershell
   # Windows (PowerShell, permanent)
   [Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\codeql", "User")
   ```

   ```bash
   # macOS / Linux
   echo 'export PATH="/opt/codeql:$PATH"' >> ~/.bashrc && source ~/.bashrc
   ```

### VS Code extension

1. Install **CodeQL** by GitHub from the Extensions marketplace
2. Set CLI path in Settings → `CodeQL: Cli Executable Path`
3. Verify: CodeQL icon appears in the sidebar with **Databases**, **Queries**, and **Variant Analysis** panels

### Import a database in VS Code

1. Open this repository in VS Code
2. CodeQL sidebar → **Databases** → **+** → **From a folder**
3. Select `src/test-db` (after creating it)
4. Right-click → **Set as Current Database**

### Install query pack dependencies

```bash
codeql pack install my-custom-queries/python/
codeql pack install my-custom-queries/cpp/
```

---

## Appendix B: Cross-Language Query Reference

Selected official query IDs across languages (from GitHub's built-in packs):

| Vulnerability | C/C++ | Java | Python | JS/TS | Go | CWE |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Command injection | `cpp/command-line-injection` | `java/command-line-injection` | `py/command-line-injection` | `js/command-line-injection` | `go/command-injection` | 78 |
| SQL injection | — | `java/sql-injection` | `py/sql-injection` | — | `go/sql-injection` | 89 |
| Path injection | `cpp/path-injection` | `java/path-injection` | `py/path-injection` | `js/path-injection` | `go/path-injection` | 22, 73 |
| XSS | `cpp/cgi-xss` | `java/reflective-xss` | `py/reflective-xss` | `js/reflective-xss` | `go/reflective-xss` | 79 |
| Unsafe deserialization | `cpp/unsafe-deserialization` | `java/unsafe-deserialization` | `py/unsafe-deserialization` | `js/unsafe-deserialization` | `go/unsafe-deserialization` | 502 |
| Hard-coded credentials | `cpp/hardcoded-credentials` | `java/hardcoded-credentials` | `py/hardcoded-credentials` | `js/hardcoded-credentials` | `go/hardcoded-credentials` | 259, 798 |
| Weak cryptography | `cpp/weak-crypto` | `java/weak-cryptographic-algorithm` | `py/weak-cryptographic-algorithm` | `js/weak-cryptographic-algorithm` | `go/weak-cryptographic-algorithm` | 327 |

---

*Report version: aligned with repository structure as of 2026. For the slide presentation, see [CodeQL.pptx](CodeQL.pptx).*
