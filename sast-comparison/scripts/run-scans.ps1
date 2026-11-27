[CmdletBinding()]
<#
.SYNOPSIS
    Scan one project with CodeQL, Semgrep, or both.

.EXAMPLE
    .\run-scans.ps1
    Prompts for all project-specific settings.

.EXAMPLE
    .\run-scans.ps1 -QuerySuite security-extended -IncludeSemgrep

.EXAMPLE
    .\run-scans.ps1 -ForceDatabaseRebuild

.EXAMPLE
    .\run-scans.ps1 -Interactive

.EXAMPLE
    .\run-scans.ps1 -NonInteractive -Scanner semgrep -SourceRoot <folder>
#>
param(
    [string]$CodeQL = "codeql",
    [string]$Semgrep = "semgrep",
    [string]$QuerySuite = "default",
    [string]$SourceRoot,
    [string]$DatabaseRoot,
    [string]$ResultRoot,
    [string]$Language,
    [string]$BuildCommand,
    [ValidateSet("py", "python", "python3")]
    [string]$PythonExecutable = "python",
    [string]$Scanner = "codeql",
    [switch]$IncludeSemgrep,
    [switch]$ForceDatabaseRebuild,
    [switch]$Interactive,
    [switch]$NonInteractive,
    [switch]$ListOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$Root = $PSScriptRoot
if (-not $SourceRoot) {
    $SourceRoot = $Root
}
if (-not $DatabaseRoot) {
    $DatabaseRoot = Join-Path $Root "codeql-databases"
}
if (-not $ResultRoot) {
    $ResultRoot = Join-Path $Root "scan-results"
}
$ScriptVersion = 7

function Resolve-Tool([string]$Command, [string]$DisplayName) {
    $resolved = Get-Command $Command -ErrorAction SilentlyContinue
    if (-not $resolved) {
        throw "$DisplayName was not found on PATH. Install it or pass its executable path."
    }
    return $resolved.Source
}

function Get-CodeQLLanguages([string]$Tool) {
    $lines = @(& $Tool "resolve" "languages")
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to retrieve the languages supported by CodeQL."
    }

    $languages = @($lines | ForEach-Object {
        $parts = $_.ToString().Trim() -split "\s+", 2
        if ($parts.Count -gt 0 -and $parts[0]) {
            $parts[0]
        }
    } | Sort-Object -Unique)
    if ($languages.Count -eq 0) {
        throw "CodeQL returned no supported languages."
    }
    return $languages
}

function Get-CodeQLPythonDirectory([string]$ExecutableName) {
    $arguments = @("-c", "import sys; print(sys.executable) if sys.version_info[0] == 3 else sys.exit(1)")
    if ($ExecutableName -eq "py") {
        $arguments = @("-3") + $arguments
    }

    $executable = & $ExecutableName @arguments 2>$null
    if ($LASTEXITCODE -eq 0 -and $executable) {
        return Split-Path -Parent $executable.Trim()
    }
    return $null
}

function Read-YesNo([string]$Prompt, [bool]$Default) {
while ($true) {
    $suffix = if ($Default) { "[Y/n]" } else { "[y/N]" }
    $answer = Read-Host "$Prompt $suffix"
    if (-not $answer) {
        return $Default
    }
    switch ($answer.Trim().ToLowerInvariant()) {
        "y" { return $true }
        "yes" { return $true }
        "n" { return $false }
        "no" { return $false }
        default { Write-Host "Please enter y/yes or n/no." -ForegroundColor Yellow }
    }
}
}

function Read-ExistingDirectory([string]$Prompt, [string]$Default) {
while ($true) {
    $answer = Read-Host "$Prompt [$Default]"
    if ($null -eq $answer) {
        throw "Input ended while reading a directory path."
    }
    $path = if ($answer.Trim()) { $answer.Trim() } else { $Default }
    if (-not [System.IO.Path]::IsPathRooted($path)) {
        $path = Join-Path $Root $path
    }
    if (Test-Path -LiteralPath $path -PathType Container) {
        return [System.IO.Path]::GetFullPath($path)
    }
    Write-Host "Directory not found. Enter a valid path or press Enter for [$Default]." -ForegroundColor Yellow
}
}

function Read-OutputDirectory([string]$Prompt, [string]$Default) {
while ($true) {
    $answer = Read-Host "$Prompt [$Default]"
    if ($null -eq $answer) {
        throw "Input ended while reading an output directory."
    }
    $path = if ($answer.Trim()) { $answer.Trim() } else { $Default }
    if (-not [System.IO.Path]::IsPathRooted($path)) {
        $path = Join-Path $Root $path
    }
    try {
        New-Item -ItemType Directory -Force -Path $path -ErrorAction Stop | Out-Null
        return [System.IO.Path]::GetFullPath($path)
    }
    catch {
        Write-Host "That path is not valid or cannot be created. Try again." -ForegroundColor Yellow
    }
}
}

function Get-DefaultSourceRoot {
    $candidates = @(Get-ChildItem -LiteralPath $Root -Directory -Force |
        Where-Object {
            $_.Name -notin @("codeql-databases", "scan-results", ".git") -and
            $_.Name -notmatch "-db$" -and
            -not (Test-Path -LiteralPath (Join-Path $_.FullName "codeql-database.yml") -PathType Leaf)
        })
    if ($candidates.Count -eq 1) {
        return $candidates[0].FullName
    }
    return $Root
}

function Get-ProjectName([string]$Path) {
    $name = Split-Path -Leaf $Path.TrimEnd("\")
    if (-not $name) {
        $name = Split-Path -Leaf (Split-Path -Parent $Path.TrimEnd("\"))
    }
    return $name
}

function Resolve-ConfiguredPath([string]$Path) {
    if (-not [System.IO.Path]::IsPathRooted($Path)) {
        $Path = Join-Path $Root $Path
    }
    return [System.IO.Path]::GetFullPath($Path)
}

function Initialize-InteractiveOptions {
    if (-not $Interactive) {
        return
    }

    while ($true) {
        Write-Host "Select scanner: 1 = CodeQL, 2 = Semgrep, 3 = Both"
        $scannerChoice = Read-Host "Scanner [1]"
        switch ($scannerChoice.Trim()) {
            "" { $script:Scanner = "codeql"; break }
            "1" { $script:Scanner = "codeql"; break }
            "2" { $script:Scanner = "semgrep"; break }
            "3" { $script:Scanner = "both"; break }
            default { Write-Host "Please enter 1, 2, or 3." -ForegroundColor Yellow }
        }
        if ($script:Scanner -in @("codeql", "semgrep", "both")) { break }
    }

    if ($script:Scanner -in @("codeql", "both")) {
        $codeqlPath = Resolve-Tool $CodeQL "CodeQL"
        $availableLanguages = @(Get-CodeQLLanguages $codeqlPath)
        Write-Host "Available CodeQL languages (Semgrep uses its own automatic language detection):"
        for ($index = 0; $index -lt $availableLanguages.Count; $index++) {
            Write-Host ("  {0}. {1}" -f ($index + 1), $availableLanguages[$index])
        }
        while ($true) {
            $languageChoice = Read-Host "Enter the number for the CodeQL language"
            $languageNumber = 0
            if ([int]::TryParse($languageChoice, [ref]$languageNumber) -and
                $languageNumber -ge 1 -and $languageNumber -le $availableLanguages.Count) {
                $script:Language = $availableLanguages[$languageNumber - 1]
                Write-Host "Selected CodeQL language: $($script:Language)"
                break
            }
            Write-Host "Invalid selection. Enter one of the displayed language numbers." -ForegroundColor Yellow
        }
    }
    elseif ($script:Scanner -eq "semgrep") {
        Write-Host "Semgrep will automatically detect and scan all supported languages in the project."
    }

    if ($script:Scanner -in @("codeql", "both")) {
        $script:BuildCommand = $null
        $build = Read-Host "Build command, if required; leave blank for interpreted languages"
        if ($build) {
            $script:BuildCommand = $build.Trim()
        }
    }

    if ($script:Scanner -in @("codeql", "both")) {
        while ($true) {
            $suite = Read-Host "Query suite (default/security-and-quality/security-extended). Press Enter to use '$QuerySuite'"
            if (-not $suite) {
                break
            }
            if ($suite.Trim() -in @("default", "security-and-quality", "security-extended")) {
                $script:QuerySuite = $suite.Trim()
                break
            }
            Write-Host "Invalid query suite. Enter security-and-quality or security-extended." -ForegroundColor Yellow
        }

        $script:ForceDatabaseRebuild = Read-YesNo "Force CodeQL database rebuild?" ([bool]$ForceDatabaseRebuild)
    }
    elseif ($script:Scanner -eq "semgrep") {
        Write-Host "No CodeQL language, build command, query suite, or database rebuild is required for Semgrep."
    }

    $sourceDefault = Get-DefaultSourceRoot
    $script:SourceRoot = Read-ExistingDirectory "Project source folder (full or relative path)" $sourceDefault
    if ($script:Scanner -in @("codeql", "both")) {
        $script:DatabaseRoot = Read-OutputDirectory "Database root (full or relative path)" $DatabaseRoot
    }
    $script:ResultRoot = Read-OutputDirectory "Results root (full or relative path)" $ResultRoot
}

function New-ProjectFromParameters {
    if ($Scanner -in @("codeql", "both") -and -not $Language) {
        throw "Language is required. Run without -NonInteractive to enter it in the terminal."
    }

    $project = @{
        Name = Get-ProjectName $SourceRoot
        Language = if ($Language) { $Language.Trim().ToLowerInvariant() } else { $null }
        BuildCommand = if ($BuildCommand) { $BuildCommand.Trim() } else { $null }
        PythonExecutable = $null
    }
    if ($project.Language -eq "python") {
        $project.PythonExecutable = $PythonExecutable
    }
    return $project
}

function Get-ProjectFiles([string]$Path) {
    $ignored = "\\(node_modules|build|dist|\.scannerwork|\.git|\.codeql-databases)(\\|$)"
    return @(Get-ChildItem -LiteralPath $Path -Recurse -File -ErrorAction Stop |
        Where-Object { $_.FullName -notmatch $ignored })
}

function Get-SourceState([string]$Path) {
    $files = Get-ProjectFiles $Path
    if ($files.Count -eq 0) {
        throw "No source files were found in $Path."
    }

    $latest = ($files | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1).LastWriteTimeUtc
    return @{
        FileCount = $files.Count
        LatestWriteTimeUtc = $latest.ToString("o")
    }
}

function Read-Manifest([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return $null
    }
    try {
        return Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    }
    catch {
        Write-Warning "Ignoring invalid database manifest: $Path"
        return $null
    }
}

function Assert-SarifOutput([string]$Path, [string]$ScannerName) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "$ScannerName did not produce a SARIF file: $Path"
    }

    try {
        $sarif = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    }
    catch {
        throw "$ScannerName produced invalid SARIF JSON at $Path. Check the installed scanner version and its output."
    }

    if (-not $sarif.version -or $null -eq $sarif.runs) {
        throw "$ScannerName produced an incomplete SARIF document at $Path."
    }
}

function Test-DatabaseCurrent($Project, [string]$Database, $SourceState) {
    $manifestPath = Join-Path $Database ".scan-manifest.json"
    $manifest = Read-Manifest $manifestPath
    if ($manifest) {
        $manifestBuildCommand = if ($manifest.PSObject.Properties.Name -contains "BuildCommand") {
            $manifest.BuildCommand
        } else {
            $null
        }
        $manifestPythonExecutable = if ($manifest.PSObject.Properties.Name -contains "PythonExecutable") {
            $manifest.PythonExecutable
        } else {
            $null
        }
        return $manifest.ScriptVersion -eq $ScriptVersion -and
            $manifest.Language -eq $Project.Language -and
            $manifestBuildCommand -eq $Project.BuildCommand -and
            $manifestPythonExecutable -eq $Project.PythonExecutable -and
            $manifest.SourcePath -eq $SourceRoot -and
            $manifest.FileCount -eq $SourceState.FileCount -and
            $manifest.LatestWriteTimeUtc -eq $SourceState.LatestWriteTimeUtc
    }

    $metadata = Join-Path $Database "codeql-database.yml"
    if (-not (Test-Path -LiteralPath $metadata -PathType Leaf)) {
        return $false
    }

    $metadataText = Get-Content -LiteralPath $metadata -Raw
    if ($metadataText -notmatch "(?m)^finalised:\s*true\s*$") {
        return $false
    }
    $expectedSource = $SourceRoot.Replace("\", "/")
    if ($metadataText -notmatch [regex]::Escape($expectedSource) -and
        $metadataText -notmatch [regex]::Escape($SourceRoot)) {
        return $false
    }

    $databaseTime = (Get-Item -LiteralPath $metadata).LastWriteTimeUtc
    return $databaseTime -ge ([DateTime]::Parse($SourceState.LatestWriteTimeUtc).ToUniversalTime())
}

function Invoke-CodeQL([string]$Tool, $Project) {
    $source = $SourceRoot
    $database = Join-Path $DatabaseRoot $Project.Name
    $state = Get-SourceState $source
    $current = -not $ForceDatabaseRebuild -and
        (Test-Path -LiteralPath $database -PathType Container) -and
        (Test-DatabaseCurrent $Project $database $state)

    if ($current) {
        Write-Host "[CodeQL] Reusing current database: $($Project.Name)"
    }
    else {
        Write-Host "[CodeQL] Building database: $($Project.Name)"
        New-Item -ItemType Directory -Force -Path $DatabaseRoot | Out-Null
        $createArgs = @(
            "database", "create", $database,
            "--language=$($Project.Language)",
            "--source-root=$source",
            "--overwrite"
        )
        if ($Project.BuildCommand) {
            $createArgs += "--command=$($Project.BuildCommand)"
        }
        else {
            $createArgs += "--build-mode=none"
        }
        if ($Project.Language -eq "python") {
            $createArgs += "--extractor-option=python:python_executable_name=$($Project.PythonExecutable)"
        }
        Write-Host "[CodeQL] Source: $source"
        Write-Host "[CodeQL] Build mode: $(if ($createArgs -contains '--build-mode=none') { 'none' } else { 'manual' })"

        Push-Location $source
        try {
            $previousErrorActionPreference = $ErrorActionPreference
            $previousPath = $env:PATH
            try {
                $ErrorActionPreference = "Continue"
                if ($Project.Language -eq "python") {
                    $pythonDirectory = Get-CodeQLPythonDirectory $Project.PythonExecutable
                    if (-not $pythonDirectory) {
                        throw "CodeQL Python extraction requires a Python 3 runtime compatible with the installed CodeQL version. Install one or configure the selected Python executable."
                    }
                    $env:PATH = "$pythonDirectory;$previousPath"
                    Write-Host "[CodeQL] Python runtime: $pythonDirectory"
                }
                & $Tool @createArgs
                $exitCode = $LASTEXITCODE
            }
            finally {
                $ErrorActionPreference = $previousErrorActionPreference
                $env:PATH = $previousPath
            }
            if ($exitCode -ne 0) {
                throw "CodeQL database creation failed for $($Project.Name) with exit code $exitCode."
            }
        }
        finally {
            Pop-Location
        }

        $manifest = @{
            ScriptVersion = $ScriptVersion
            Language = $Project.Language
            BuildCommand = $Project.BuildCommand
            PythonExecutable = $Project.PythonExecutable
            SourcePath = $source
            FileCount = $state.FileCount
            LatestWriteTimeUtc = $state.LatestWriteTimeUtc
        } | ConvertTo-Json
        $manifest | Set-Content -LiteralPath (Join-Path $database ".scan-manifest.json") -Encoding utf8
    }

    New-Item -ItemType Directory -Force -Path $ResultRoot | Out-Null
    $output = Join-Path $ResultRoot "$($Project.Name)-$QuerySuite.sarif"
    Write-Host "[CodeQL] Analyzing $($Project.Name) ($QuerySuite)"
    $analyzeArgs = @(
        "database", "analyze", $database,
        "--format=sarifv2.1.0",
        "--output=$output"
    )
    if ($QuerySuite -ne "default") {
        $analyzeArgs += @(
            "--",
            "codeql/$($Project.Language)-queries:codeql-suites/$($Project.Language)-$QuerySuite.qls"
        )
    }
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = "Continue"
        & $Tool @analyzeArgs
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }
    if ($exitCode -ne 0) {
        throw "CodeQL analysis failed for $($Project.Name) with exit code $exitCode."
    }
    Assert-SarifOutput $output "CodeQL"
}

function Invoke-Semgrep([string]$Tool, $Project) {
    $source = $SourceRoot
    $output = Join-Path $ResultRoot "$($Project.Name)-semgrep.sarif"
    Write-Host "[Semgrep] Scanning $($Project.Name)"
    $previousErrorActionPreference = $ErrorActionPreference
    $previousPythonUtf8 = $env:PYTHONUTF8
    try {
        $ErrorActionPreference = "Continue"
        $env:PYTHONUTF8 = "1"
        & $Tool "scan" "--config" "auto" "--sarif" "--output" $output $source
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
        if ($null -eq $previousPythonUtf8) {
            Remove-Item Env:PYTHONUTF8 -ErrorAction SilentlyContinue
        } else {
            $env:PYTHONUTF8 = $previousPythonUtf8
        }
    }
    if ($exitCode -ne 0) {
        throw "Semgrep scan failed for $($Project.Name) with exit code $exitCode."
    }
    Assert-SarifOutput $output "Semgrep"
}

if ($Interactive -and $NonInteractive) {
    throw "Use either -Interactive or -NonInteractive, not both."
}
if (-not $Interactive -and -not $NonInteractive -and -not $ListOnly) {
    $Interactive = $true
}
Initialize-InteractiveOptions

if ($ListOnly) {
    Write-Output "This script scans one project at a time."
    Write-Output "Interactive: .\run-scans.ps1"
    Write-Output "Noninteractive: .\run-scans.ps1 -NonInteractive -Scanner codeql -SourceRoot <folder> -Language <language>"
    exit 0
}

$validScanners = @("codeql", "semgrep", "both")
if ($Scanner -notin $validScanners) {
    throw "Scanner must be codeql, semgrep, or both."
}
if ($IncludeSemgrep -and $Scanner -eq "codeql") {
    $Scanner = "both"
}

$SourceRoot = Resolve-ConfiguredPath $SourceRoot
$DatabaseRoot = Resolve-ConfiguredPath $DatabaseRoot
$ResultRoot = Resolve-ConfiguredPath $ResultRoot
if (-not (Test-Path -LiteralPath $SourceRoot -PathType Container)) {
    throw "Source root does not exist: $SourceRoot"
}
$project = New-ProjectFromParameters
$runCodeQL = $Scanner -in @("codeql", "both")
$runSemgrep = $Scanner -in @("semgrep", "both")
if ($runCodeQL -and $QuerySuite -notin @("default", "security-and-quality", "security-extended")) {
    throw "QuerySuite must be default, security-and-quality, or security-extended."
}
$codeqlTool = $null
$semgrepTool = $null
if ($runCodeQL) {
    $codeqlTool = Resolve-Tool $CodeQL "CodeQL"
    if ($Language -and -not ((Get-CodeQLLanguages $codeqlTool) -contains $Language.Trim().ToLowerInvariant())) {
        throw "Unsupported CodeQL language '$Language'. Run CodeQL 'resolve languages' to see available language identifiers."
    }
}
if ($runSemgrep) {
    $semgrepTool = Resolve-Tool $Semgrep "Semgrep"
}

if ($runCodeQL) {
    Invoke-CodeQL $codeqlTool $project
}
if ($runSemgrep) {
    Invoke-Semgrep $semgrepTool $project
}

Write-Host "Scanning complete. SARIF results are in $ResultRoot."
