# SAST Tool Comparison — CodeQL vs Semgrep

A reproducible comparison of two static application security testing (SAST)
tools against five intentionally vulnerable codebases. The repository packages
the test source code, the raw scanner output, the normalized result datasets,
and the written summary so the whole study can be re-run and audited.

- **Scanners:** CodeQL (GitHub) and Semgrep
- **Languages:** Java, Node.js (JavaScript), Python, TypeScript, PHP
- **Output:** 209 raw SARIF detections → 74 normalized records → 55
  project-level vulnerability categories → 55-row comparison matrix

> **Warning:** Every project under `source-codes/` is *intentionally*
> vulnerable. Do not deploy any of it, and do not run the sample applications
> on a public network.

---

## Results at a glance

Consolidated severity distribution of the 74 normalized records:

| Severity | Records |
|---|---:|
| Critical | 7 |
| High | 42 |
| Medium | 23 |
| Low | 2 |
| **Total** | **74** |

| Project | CodeQL default | CodeQL extended | Semgrep | Detailed records |
|---|---:|---:|---:|---:|
| Java | 4 | 4 | 17 | 10 |
| Node.js | 8 | 9 | 10 | 11 |
| Python | 11 | 11 | 40 | 23 |
| TypeScript | 12 | 13 | 16 | 19 |
| PHP | — | — | 54 | 11 |
| **Total** | **35** | **37** | **137** | **74** |

Raw detection counts include duplicates: the same weakness is frequently
reported by several tools, query suites, and rules. The 74 normalized records
are deduplicated findings, not 74 independently exploitable vulnerabilities.
See [`summary.md`](summary.md) for the full analysis and per-project detail.

Normalized records by tool:

| Project | CodeQL | Semgrep | Total |
|---|---:|---:|---:|
| Java | 4 | 6 | 10 |
| Node.js | 7 | 4 | 11 |
| Python | 7 | 16 | 23 |
| TypeScript | 12 | 7 | 19 |
| PHP | — | 11 | 11 |
| **Total** | **30** | **44** | **74** |

---

## Repository layout

```text
.
├── README.md              <- this file
├── .gitignore
├── summary.md             <- narrative report: methodology, findings, triage
├── results.csv            <- 55-row pivot matrix (project x vulnerability x tool)
├── real_results.csv       <- 74 detailed records incl. source path, rule ID, remarks
├── scripts/
│   ├── run-scans.ps1      <- PowerShell runner for CodeQL and Semgrep
│   └── RUN-SCANS.md       <- user guide for the runner
├── source-codes/          <- the five intentionally vulnerable projects
│   ├── java-code-examples/
│   ├── nodejs-code-examples/
│   ├── python-main/
│   ├── typescript-app-main/
│   └── php-code-examples-master/
└── results/               <- raw scanner output
    └── *.sarif            <- CodeQL (default + extended) and Semgrep results
```

### `real_results.csv` columns

`real_results.csv` is the detailed record set (74 rows) and the authoritative
source referenced from `summary.md`. `results.csv` is the pivot view built from
it, with one row per project/vulnerability and one column per CodeQL query
suite and Semgrep.

| Column | Meaning |
|---|---|
| `Project` | Test project the finding belongs to |
| `Tool` | Detecting scanner (`CodeQL` or `Semgrep`) |
| `Vulnerability` | Normalized vulnerability category |
| `Severity` | Normalized severity used for cross-tool comparison |
| `False Positive?` | `No`, `Yes (...)` with a reason, `Mixed - ...`, or `Needs review (...)` |
| `Rule IDs` | Scanner-native rule/query identifiers |
| `Scanner levels` | Native severity level reported by the scanner |
| `Security severity / CVSS` | CodeQL security-severity score where available |
| `Precision` | CodeQL/Semgrep precision metadata |
| `Scanner message / remarks` | Verbatim scanner message |
| `Source Path` | Path relative to the repository root, e.g. `source-codes/python-main/app.py` |
| `Tags` | Scanner tags (CWE, security, external/...) |
| `Remarks` | Cross-tool overlap notes (`Detected by: CodeQL, Semgrep`) |

---

## Reproducing the scans

### Prerequisites

- Windows with PowerShell 5.1 or 7
- [CodeQL CLI](https://github.com/github/codeql-cli-binaries/releases) on `PATH`
- [Semgrep](https://semgrep.dev/docs/getting-started/) on `PATH`
- Language toolchains as needed: JDK + Ant (Java), Node.js (Node/TypeScript),
  Python 3 (Python), PHP 8 with the PDO SQLite extension (PHP)

### Running CodeQL and Semgrep

`scripts/run-scans.ps1` scans one project with CodeQL, Semgrep, or both, and
writes SARIF output. Interactive mode:

```powershell
.\scripts\run-scans.ps1
```

Non-interactive, both scanners, extended CodeQL suite:

```powershell
.\scripts\run-scans.ps1 `
    -NonInteractive `
    -Scanner both `
    -SourceRoot ".\source-codes\python-main" `
    -Language python `
    -QuerySuite security-extended `
    -ResultRoot ".\results"
```

Repeat for each project with the matching `-Language`:

| Project | `-Language` | Notes |
|---|---|---|
| `java-code-examples` | `java` | Needs `-BuildCommand` (`ant`) or build mode `none` |
| `nodejs-code-examples` | `javascript` | Build mode `none` |
| `python-main` | `python` | Build mode `none` |
| `typescript-app-main` | `javascript` | Build mode `none` |
| `php-code-examples-master` | — | Semgrep only; CodeQL has no PHP support |

See [`scripts/RUN-SCANS.md`](scripts/RUN-SCANS.md) for the full parameter
reference, database reuse rules, and query-suite options.

### Regenerating the comparison matrix

`real_results.csv` (detailed records) and `results.csv` (pivot matrix) were
assembled from the raw SARIF outputs in `results/`, and `summary.md`
summarizes them. The build scripts that produced the CSVs are not part of this
repository; the datasets are included as the final, reviewed artifacts.

---

## How to read the results

1. **Raw detections ≠ vulnerabilities.** 209 SARIF results collapse to 74
   normalized records and 55 project-level categories.
2. **Cross-tool agreement matters.** Of the 55 project/vulnerability
   categories, 19 were flagged by both CodeQL and Semgrep, 11 by CodeQL only,
   and 25 by Semgrep only. At record level, 38 of the 74 records were flagged
   by all three sources (CodeQL default, CodeQL extended, Semgrep). Agreement
   raises confidence but is not proof of exploitability.
3. **Some findings are intentionally not real defects.** They are labelled in
   the `False Positive?` column:
   - Java and Python CSRF findings come from a Django rule applied to non-Django
     templates.
   - Several PHP `src/tool-examples/*` findings are synthetic scanner demo
     scripts, not application code.
   - Node.js and TypeScript rate-limiting findings depend on deployment
     architecture and are marked `Needs review`.
4. **PHP has no CodeQL coverage.** CodeQL has no PHP front end, so PHP compares
   Semgrep results only.

---

## License and attribution

The five sample projects retain their original licences and provenance:

| Project | Origin / licence |
|---|---|
| `java-code-examples` | Educational sample app (see its `README.md`) |
| `nodejs-code-examples` | Educational sample snippets |
| `python-main` | Educational Flask sample app (see its `README.md`) |
| `typescript-app-main` | MIT — see its `README.md` |
| `php-code-examples-master` | MIT (see its bundled `LICENSE`) |

The comparison data (`results.csv`, `real_results.csv`, `summary.md`) and the
scanning script (`scripts/run-scans.ps1`, `scripts/RUN-SCANS.md`) were produced
for this study.

This material is published for security education, scanner comparison, and
triage-process evaluation.
