# `run-scans.ps1` User Guide

`run-scans.ps1` scans one source-code project with CodeQL, Semgrep, or both
tools. The script writes SARIF (`.sarif`) files that can be reviewed by SARIF
viewers or consumed by later result-processing scripts.

The script is intended for authorized security testing and educational
projects. Only scan source code that you own or have permission to analyze.
Do not run vulnerable example applications on a public or production system.

## 1. Prerequisites

### 1.1 Operating system and shell

- Windows with PowerShell 5.1 or PowerShell 7.
- A terminal opened in the directory containing `run-scans.ps1`, or the script
  invoked with its full path.
- Permission to read the source project and create the database/result
  directories.
- Enough disk space for CodeQL databases and SARIF output. CodeQL databases can
  be substantially larger than the source project.

Check the PowerShell version:

```powershell
$PSVersionTable.PSVersion
```

If PowerShell prevents locally created scripts from running, inspect the
current policy:

```powershell
Get-ExecutionPolicy -List
```

Use an organization-approved policy change if one is required. Do not disable
security controls globally just to run this script.

### 1.2 CodeQL

CodeQL is required for CodeQL scans and optional for Semgrep-only scans.

1. Install the CodeQL CLI from the official GitHub CodeQL documentation.
2. Put the CodeQL CLI directory on `PATH`, or pass its executable path with
   `-CodeQL`.
3. Verify that PowerShell can resolve it:

```powershell
codeql version
codeql resolve languages
```

The script asks CodeQL which language identifiers are available and validates
the requested `-Language` against that list. Use the exact identifier returned
by `codeql resolve languages`, such as `python`, `javascript`, `java`, or
`typescript`.

For Python CodeQL extraction, the script requires a Python 3 runtime that is
compatible with the installed CodeQL version. The script does not hard-code a
specific Python minor version. It resolves the configured executable and
temporarily uses the available Python 3 runtime while CodeQL creates the
database.

When using the Windows Python launcher, verify the default Python 3 runtime:

```powershell
py -3 --version
py -3 -c "import sys; print(sys.executable)"
```

The `-PythonExecutable` value is passed to CodeQL as the extractor executable
name. It may be `py`, `python`, or `python3`. The selected command must resolve
to Python 3, and that version must be supported by the installed CodeQL
release. A newer Python release is usable only after the installed CodeQL
release supports it.

### 1.3 Semgrep

Semgrep is required for Semgrep scans and optional for CodeQL-only scans.

1. Install Semgrep using the official Semgrep installation instructions.
2. Put the Semgrep executable on `PATH`, or pass its executable path with
   `-Semgrep`.
3. Verify it:

```powershell
semgrep --version
```

The script uses Semgrep's automatic ruleset (`--config auto`) and writes SARIF
output. Automatic rules may require network access, depending on the Semgrep
installation and cache state.

### 1.4 Build dependencies

Build dependencies are project-specific. Install the compiler, package
manager, SDK, and project dependencies required by the source project before a
CodeQL build-mode scan.

Examples include:

- Java: a supported JDK and the project's Gradle, Maven, or Ant dependencies.
- JavaScript/TypeScript: Node.js and the project's package dependencies.
- Compiled projects: the compiler and any generated files required by the
  build.

Interpreted languages can normally use CodeQL's `--build-mode=none`, which is
what the script selects when no `-BuildCommand` is supplied.

## 2. Quick start

From the directory containing the script:

```powershell
.\run-scans.ps1
```

With no mode switch, the script enters interactive mode and asks for the
scanner, language, build command, query suite, source directory, database
directory, and result directory as applicable.

For a CodeQL scan with explicit settings:

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner codeql `
    -SourceRoot "C:\Projects\my-python-app" `
    -Language python `
    -QuerySuite security-extended
```

For a Semgrep-only scan:

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner semgrep `
    -SourceRoot "C:\Projects\my-app"
```

For both scanners:

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner both `
    -SourceRoot "C:\Projects\my-app" `
    -Language javascript
```

`-IncludeSemgrep` is a convenience option for changing the default CodeQL
scanner selection to both scanners:

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -SourceRoot "C:\Projects\my-app" `
    -Language javascript `
    -IncludeSemgrep
```

## 3. Operating modes

### Interactive mode

Use `-Interactive`, or omit both `-Interactive` and `-NonInteractive`:

```powershell
.\run-scans.ps1 -Interactive
```

The prompts are conditional:

1. Select CodeQL, Semgrep, or both.
2. For CodeQL, select a language from the languages reported by CodeQL.
3. For CodeQL, enter a build command or leave it blank for build mode `none`.
4. For CodeQL, select a query suite.
5. For CodeQL, decide whether to force a database rebuild.
6. Select the source directory.
7. Select the CodeQL database directory when CodeQL is enabled.
8. Select the SARIF results directory.

Relative paths entered at the prompts are resolved relative to the directory
containing the script. Existing source directories are required; output
directories are created automatically.

### Non-interactive mode

Use `-NonInteractive` for automation and repeatable runs:

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner codeql `
    -SourceRoot "C:\Projects\my-app" `
    -Language python
```

For CodeQL, `-Language` is required in non-interactive mode. For Semgrep-only
scans, a language is not required because Semgrep detects supported languages
automatically.

Use absolute paths in automation where possible. Relative paths are resolved
relative to the script directory, not the current directory.

### List-only mode

Use `-ListOnly` to print the basic invocation forms without scanning:

```powershell
.\run-scans.ps1 -ListOnly
```

Do not combine `-ListOnly` with `-Interactive`; interactive initialization
occurs before the list-only exit.

## 4. Parameters

| Parameter | Default | Description |
|---|---|---|
| `-CodeQL <string>` | `codeql` | CodeQL command or executable path. |
| `-Semgrep <string>` | `semgrep` | Semgrep command or executable path. |
| `-QuerySuite <string>` | `default` | CodeQL suite: `default`, `security-and-quality`, or `security-extended`. |
| `-SourceRoot <path>` | Script directory unless selected interactively | Project source directory to scan. It must already exist. |
| `-DatabaseRoot <path>` | `codeql-databases` below the script directory | Root directory for CodeQL databases. Used only when CodeQL runs. |
| `-ResultRoot <path>` | `scan-results` below the script directory | Directory for SARIF output. Created if needed. |
| `-Language <string>` | None | CodeQL language identifier. Required for non-interactive CodeQL scans. |
| `-BuildCommand <string>` | None | Build command passed to CodeQL. Omit for build mode `none`. |
| `-PythonExecutable <string>` | `python` | Python 3 executable name used by the CodeQL Python extractor. Accepted values are `py`, `python`, and `python3`. |
| `-Scanner <string>` | `codeql` | Scanner selection: `codeql`, `semgrep`, or `both`. |
| `-IncludeSemgrep` | Off | Changes the default `codeql` selection to `both`. |
| `-ForceDatabaseRebuild` | Off | Rebuilds the CodeQL database even if the cached database is current. |
| `-Interactive` | Automatically selected when no mode is given | Prompts for project-specific settings. |
| `-NonInteractive` | Off | Uses command-line values without prompts. |
| `-ListOnly` | Off | Prints usage forms and exits without scanning. |

`-Interactive` and `-NonInteractive` cannot be used together. The scanner
value is case-sensitive in the documented examples and must resolve to one of
the three supported values.

## 5. CodeQL build behavior

When CodeQL is enabled, the script creates or reuses one database per project:

```text
<DatabaseRoot>\<ProjectName>\
```

The project name is taken from the final component of `-SourceRoot`.

### Interpreted or no-build scan

If `-BuildCommand` is omitted, the script invokes CodeQL with:

```text
--build-mode=none
```

Use this for languages and projects that do not require a compilation step.

### Manual build scan

If `-BuildCommand` is supplied, the script passes it to CodeQL as
`--command=<BuildCommand>` and runs CodeQL from the source directory:

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner codeql `
    -SourceRoot "C:\Projects\my-java-app" `
    -Language java `
    -BuildCommand "mvn -DskipTests package"
```

The command must be valid in the source directory and must return a successful
exit code.

### Database reuse

Before creating a database, the script checks the database manifest and source
state. It reuses the database only when the following values still match:

- Script version.
- CodeQL language.
- Build command.
- Python executable setting.
- Source path.
- Number of source files.
- Latest source-file modification time.

The script ignores common generated or dependency directories when calculating
source state, including `node_modules`, `build`, `dist`, `.scannerwork`, `.git`,
and `.codeql-databases`.

Force a rebuild when the database may be stale despite unchanged metadata:

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner codeql `
    -SourceRoot "C:\Projects\my-app" `
    -Language javascript `
    -ForceDatabaseRebuild
```

## 6. Query suites

The following CodeQL query-suite values are accepted:

- `default`: CodeQL's default suite for the selected language.
- `security-and-quality`: security and code-quality queries.
- `security-extended`: the extended security suite.

Example:

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner codeql `
    -SourceRoot "C:\Projects\my-app" `
    -Language python `
    -QuerySuite security-and-quality
```

Query-suite availability is determined by the CodeQL distribution and selected
language. The script passes non-default suites using the language-specific
CodeQL suite path.

## 7. Output files

By default, results are written under:

```text
<script directory>\scan-results\
```

CodeQL output:

```text
<ProjectName>-<QuerySuite>.sarif
```

Semgrep output:

```text
<ProjectName>-semgrep.sarif
```

CodeQL databases are written under:

```text
<script directory>\codeql-databases\<ProjectName>\
```

The database directory contains CodeQL database data and, after a successful
creation, `.scan-manifest.json`. Do not edit the manifest manually; use
`-ForceDatabaseRebuild` when a rebuild is needed.

The script reports a non-zero failure through PowerShell when:

- A requested scanner is not installed or cannot be resolved.
- The source directory does not exist or contains no scannable files.
- CodeQL cannot resolve languages.
- The selected CodeQL language or query suite is invalid.
- CodeQL database creation or analysis fails.
- Semgrep scanning fails.
- A scanner does not produce a complete, valid SARIF JSON document.

## 8. Common workflows

### Scan a Python project with CodeQL and Semgrep

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner both `
    -SourceRoot "C:\Projects\python-app" `
    -Language python `
    -PythonExecutable python `
    -QuerySuite security-extended `
    -DatabaseRoot "C:\ScanData\codeql-databases" `
    -ResultRoot "C:\ScanData\results"
```

### Scan a JavaScript project with Semgrep only

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner semgrep `
    -Semgrep "C:\Tools\semgrep.exe" `
    -SourceRoot "C:\Projects\node-app" `
    -ResultRoot "C:\ScanData\results"
```

### Scan a compiled Java project with CodeQL

```powershell
.\run-scans.ps1 `
    -NonInteractive `
    -Scanner codeql `
    -CodeQL "C:\Tools\codeql.exe" `
    -SourceRoot "C:\Projects\java-app" `
    -Language java `
    -BuildCommand "mvn -DskipTests package" `
    -QuerySuite security-extended
```

### Run the same scan again

Run the same command. CodeQL reuses the database when its manifest and source
state are current. Semgrep always performs a new scan. Add
`-ForceDatabaseRebuild` if a fresh CodeQL extraction is required.

