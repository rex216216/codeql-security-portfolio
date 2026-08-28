# Analysis Results

SARIF output files are generated locally when you run CodeQL against the sample code in `src/`. They are not committed to keep the repository small; regenerate them with the commands below.

## Python

```bash
codeql database create src/test-db --language=python --source-root=src --overwrite
codeql database analyze src/test-db --format=sarif-latest --output=results/default-results.sarif codeql/python-queries
codeql database analyze src/test-db --format=sarif-latest --output=results/security-extended-results.sarif codeql/python-queries:codeql-suites/python-security-extended.qls
codeql database analyze src/test-db --format=sarif-latest --output=results/custom-results.sarif my-custom-queries/python/
codeql database analyze src/test-db --format=sarif-latest --output=results/taint.sarif my-custom-queries/python/TaintCommandInjection.ql
```

## C/C++

```bash
codeql database create src/test_C-db --language=cpp --command="gcc -c test_C.c" --source-root=src --overwrite
codeql database analyze src/test_C-db --format=sarif-latest --output=results/c-default-results.sarif codeql/cpp-queries
codeql database analyze src/test_C-db --format=sarif-latest --output=results/c-security-extended-results.sarif codeql/cpp-queries:codeql-suites/cpp-security-extended.qls
codeql database analyze src/test_C-db --format=sarif-latest --output=results/c-custom-results.sarif my-custom-queries/cpp/
```

Open any `.sarif` file in VS Code with the [SARIF Viewer](https://marketplace.visualstudio.com/items?itemName=MS-SarifVSCode.sarif-viewer) extension.
