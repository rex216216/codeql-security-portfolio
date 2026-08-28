# My Custom CodeQL Queries

Custom security query packs for Python and C/C++ static analysis.

## Pack Structure

CodeQL requires separate packs per language. This directory contains two packs:

```
my-custom-queries/
├── python/                    # Python query pack (my-custom-queries-python)
│   ├── qlpack.yml
│   ├── CustomUtilities.qll
│   ├── catch_system.ql
│   └── TaintCommandInjection.ql
├── cpp/                       # C/C++ query pack (my-custom-queries-cpp)
│   ├── qlpack.yml
│   ├── CppUtilities.qll
│   └── find_strcpy.ql
└── codeql-suites/             # Query suite definitions
    ├── my-python-security-suite.qls
    ├── my-cpp-security-suite.qls
    └── my-security-suite.qls
```

## Prerequisites

- [CodeQL CLI](https://github.com/github/codeql-cli-binaries/releases) 2.26.0 or later
- [CodeQL extension for VS Code](https://marketplace.visualstudio.com/items?itemName=GitHub.vscode-codeql)
- Python 3.x (for analyzing Python samples)
- GCC or compatible C compiler (for analyzing C/C++ samples)

## Installation

From the repository root:

```bash
codeql pack install my-custom-queries/python/
codeql pack install my-custom-queries/cpp/
```

## Included Queries

| Query | Language | Kind | CWE | Description |
| :--- | :--- | :--- | :--- | :--- |
| `catch_system.ql` | Python | problem | CWE-078 | Detects calls to `os.system` and similar dangerous functions |
| `TaintCommandInjection.ql` | Python | path-problem | CWE-078 | Taint-tracking from `input()` to command execution sinks |
| `find_strcpy.ql` | C/C++ | problem | CWE-120 | Detects calls to `strcpy` and other unsafe string copy functions |

## Shared Libraries

| Library | Pack | Used by | Purpose |
| :--- | :--- | :--- | :--- |
| `CustomUtilities.qll` | python | `catch_system.ql` | `isDangerousFunctionCall` and related predicates |
| `CppUtilities.qll` | cpp | `find_strcpy.ql` | `isUnsafeStringCopy` |

`TaintCommandInjection.ql` uses CodeQL's built-in `SystemCommandExecution` concept and API graphs directly.

## Running Queries

### Analyze sample Python code

```bash
codeql database create src/test-db --language=python --source-root=src --overwrite
codeql database analyze src/test-db --format=sarif-latest --output=results/custom-results.sarif my-custom-queries/python/
```

### Analyze sample C/C++ code

```bash
codeql database create src/test_C-db --language=cpp --command="gcc -c test_C.c" --source-root=src --overwrite
codeql database analyze src/test_C-db --format=sarif-latest --output=results/c-custom-results.sarif my-custom-queries/cpp/
```

### View results

Open any `.sarif` file in `results/` using the VS Code SARIF Viewer extension. See [`../results/README.md`](../results/README.md) for all generation commands.

## CI/CD

Custom queries run automatically via GitHub Actions on push, pull request, and weekly schedule. See [`.github/workflows/codeql-custom.yml`](../.github/workflows/codeql-custom.yml).
