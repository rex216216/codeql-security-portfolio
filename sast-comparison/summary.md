# Static Application Security Scanning Summary

## 1. Executive summary

This report consolidates the static-analysis results for five intentionally
vulnerable projects:

- Java
- Node.js
- Python
- TypeScript
- PHP

The results combine **CodeQL** and **Semgrep** data. The scan artifacts contain
both repeated detections of the same weakness by different tools and
tool-specific findings. Therefore, this report distinguishes between:

1. **Raw SARIF detections**: individual results emitted by CodeQL or Semgrep.
2. **Normalized records**: consolidated records in `real_results.csv`.
3. **The comparison matrix**: the selected vulnerability categories and
   severities in `results.csv`.

The consolidated dataset contains **74 normalized records** covering **55
project-level vulnerability categories** across the five projects:

| Severity | Records |
|---|---:|
| Critical | 7 |
| High | 42 |
| Medium | 23 |
| Low | 2 |
| **Total** | **74** |

The highest-priority recurring weaknesses are command injection, path
traversal, SQL injection, cross-site scripting, code injection, insecure
deserialization, server-side template injection, and server-side request
forgery.

These results are appropriate for security education, scanner comparison, and
triage-process evaluation. They should not be interpreted as proof that every
reported item is exploitable in a production deployment without manual
validation.

## 2. Scope and source artifacts

### 2.1 Projects

| Project | Primary language | CodeQL coverage | Semgrep coverage |
|---|---|---|---|
| Java | Java | Yes | Yes |
| Node.js | JavaScript | Yes | Yes |
| Python | Python | Yes | Yes |
| TypeScript | JavaScript/TypeScript | Yes | Yes |
| PHP | PHP | No CodeQL support | Yes |

PHP has no CodeQL rows in the result matrix, because CodeQL has no PHP front
end. All PHP findings in this report therefore come from Semgrep.

### 2.2 Input files

- `results.csv`: the comparison matrix — one row per project/vulnerability
  pair (55 rows) with one column per CodeQL query suite and one for Semgrep.
- `real_results.csv`: detailed consolidated records, including tool,
  severity, source path, rule IDs, precision, review status, and remarks.
- `results/*.sarif`: raw CodeQL and Semgrep scan outputs.
- `summary.md`: this report.

The SARIF files used for the raw-count section were:

| Scanner | Project | Query/configuration | Raw results |
|---|---|---|---:|
| CodeQL | Java | Default | 4 |
| CodeQL | Java | Extended | 4 |
| CodeQL | Node.js | Default | 8 |
| CodeQL | Node.js | Extended | 9 |
| CodeQL | Python | Default | 11 |
| CodeQL | Python | Extended | 11 |
| CodeQL | TypeScript | Default | 12 |
| CodeQL | TypeScript | Extended | 13 |
| Semgrep | Java | Automatic rules | 17 |
| Semgrep | Node.js | Automatic rules | 10 |
| Semgrep | Python | Automatic rules | 40 |
| Semgrep | TypeScript | Automatic rules | 16 |
| Semgrep | PHP | Automatic rules | 54 |
| **Total** |  |  | **209** |

Raw results must not be added together as unique vulnerabilities because the
same weakness can be reported by multiple scanners, query suites, or rules.

## 3. Results by project

The following table combines raw SARIF counts with the normalized detailed
records from `real_results.csv`.

| Project | CodeQL default | CodeQL extended | Semgrep | Detailed records | Vulnerability categories | Severity distribution |
|---|---:|---:|---:|---:|---:|---|
| Java | 4 | 4 | 17 | 10 | 6 | 1 Critical, 6 High, 3 Medium |
| Node.js | 8 | 9 | 10 | 11 | 8 | 1 Critical, 7 High, 2 Medium, 1 Low |
| Python | 11 | 11 | 40 | 23 | 17 | 2 Critical, 13 High, 8 Medium |
| TypeScript | 12 | 13 | 16 | 19 | 13 | 3 Critical, 7 High, 8 Medium, 1 Low |
| PHP | 0 | 0 | 54 | 11 | 11 | 0 Critical, 9 High, 2 Medium |
| **Total** | **35** | **37** | **137** | **74** | **55** | **7 Critical, 42 High, 23 Medium, 2 Low** |

The detailed-record total is not the same as the number of unique source-code
locations. A normalized record can represent a finding detected by several
tools and query suites, and one rule can produce multiple raw locations.

### 3.1 Records by detecting scanner

| Project | CodeQL | Semgrep | Total |
|---|---:|---:|---:|
| Java | 4 | 6 | 10 |
| Node.js | 7 | 4 | 11 |
| Python | 7 | 16 | 23 |
| TypeScript | 12 | 7 | 19 |
| PHP | — | 11 | 11 |
| **Total** | **30** | **44** | **74** |

## 4. Project findings

### 4.1 Java

Java has 10 normalized records and 6 vulnerability categories. The severity
distribution is one Critical, six High, and three Medium.

The main security findings are:

- Insecure deserialization
- Cross-site scripting
- Path traversal
- SQL injection

CodeQL reports four core vulnerabilities in both its default and extended
configurations. Semgrep adds stack-trace exposure and a CSRF-related finding.

The CSRF finding should be treated cautiously: the rule was applied to HTML
templates in a Java project and is marked as a misapplied Django rule.

### 4.2 Node.js

Node.js has 11 normalized records and 8 vulnerability categories. The severity
distribution is one Critical, seven High, two Medium, and one Low.

The main security findings are:

- Command injection
- SQL injection
- Path traversal
- Prototype pollution
- Remote property injection
- Cross-site scripting

The extended CodeQL configuration reports one additional raw result compared
with the default configuration, including remote property injection. CodeQL
also reports missing rate limiting as a hardening concern. Its final status
depends on the deployment model and threat assumptions.

### 4.3 Python

Python has the largest number of normalized records: 23 records across 17
categories. The severity distribution is two Critical, 13 High, and eight
Medium.

The main application-security findings are:

- Command injection
- Server-side template injection
- Path traversal
- SQL injection
- Cross-site scripting
- Debug mode enabled
- Insecure deserialization
- Hardcoded secrets

Semgrep also reports configuration and infrastructure findings, including:

- Container running as root
- Public cloud storage
- Least-privilege violations
- Unsafe YAML or pickle deserialization
- Insecure host configuration
- Missing CSRF protection
- Weak or missing cloud-storage controls

Some Python findings are configuration or deployment hardening issues rather
than direct application-code vulnerabilities. They should be assessed against
the intended deployment environment.

### 4.4 TypeScript

TypeScript has 19 normalized records and 13 vulnerability categories. The
severity distribution is three Critical, seven High, eight Medium, and one Low.

The main security findings are:

- Code injection
- Command injection
- Server-side request forgery
- Cross-site scripting
- Path traversal
- Prototype pollution
- Sensitive data logging
- Open redirect
- Cookie-security weaknesses

The extended CodeQL configuration reports one additional raw result and one
additional Medium category compared with the default configuration. CodeQL
reports clear-text and client-exposed cookie findings that are not present in
the Semgrep comparison rows.

### 4.5 PHP

PHP has 11 normalized records and 11 categories. It has no Critical records in
the consolidated severity mapping, but it has nine High and two Medium records.

The main findings are:

- SQL injection
- Command injection
- Code injection
- Path traversal
- Insecure deserialization
- XML external entity processing
- Sensitive data exposure
- Weak cryptography
- Cleartext transmission
- Remote file inclusion
- Debug mode enabled

Several PHP records include both real application findings and synthetic
test-script findings. Source paths must be checked before treating each item as
a production-code issue.

## 5. Normalized comparison matrix

The following is the complete comparison matrix from `results.csv`: one row for
every project/vulnerability pair present in `real_results.csv`, sorted by
project then by descending severity. A blank cell means that the
scanner/configuration did not report that category. The severity labels are
normalized labels for comparison and do not replace the original scanner
metadata.

| Project | Vulnerability | CodeQL default | CodeQL extended | Semgrep |
|---|---|---|---|---|
| Java | Insecure Deserialization | Critical | Critical | High |
| Java | Cross-Site Scripting (XSS) | High | High | Medium |
| Java | Path Traversal | High | High | High |
| Java | SQL Injection | High | High | High |
| Java | Missing CSRF Protection |  |  | Medium |
| Java | Stack-trace Exposure |  |  | Medium |
| Node.js | Command Injection | Critical | Critical | High |
| Node.js | Missing Rate Limiting | High | High |  |
| Node.js | Path Traversal | High | High | Medium |
| Node.js | Prototype Pollution | High | High |  |
| Node.js | Remote Property Injection |  | High |  |
| Node.js | SQL Injection | High | High | High |
| Node.js | Cross-Site Scripting (XSS) | Medium | Medium |  |
| Node.js | Missing CSRF Protection |  |  | Low |
| Python | Command Injection | Critical | Critical | High |
| Python | Server-Side Template Injection | Critical | Critical | High |
| Python | Container Running as Root |  |  | High |
| Python | Cross-Site Scripting (XSS) | High | High | Medium |
| Python | Debug Mode Enabled | High | High | Medium |
| Python | Hardcoded Secret |  |  | High |
| Python | Insecure Deserialization |  |  | High |
| Python | Insecure Pickle Deserialization |  |  | High |
| Python | Path Traversal | High | High | High |
| Python | SQL Injection | High | High | High |
| Python | Unsafe YAML Deserialization |  |  | High |
| Python | Cloud Storage Publicly Accessible |  |  | Medium |
| Python | Code Injection |  |  | Medium |
| Python | Information Exposure | Medium | Medium |  |
| Python | Insecure Host Configuration |  |  | Medium |
| Python | Least Privilege Violation |  |  | Medium |
| Python | Missing CSRF Protection |  |  | Medium |
| TypeScript | Code Injection | Critical | Critical | High |
| TypeScript | Command Injection | Critical | Critical | High |
| TypeScript | Server-Side Request Forgery (SSRF) | Critical | Critical |  |
| TypeScript | Cross-Site Scripting (XSS) | High | High | Medium |
| TypeScript | Missing Rate Limiting | High | High |  |
| TypeScript | Path Traversal | High | High | Medium |
| TypeScript | Prototype Pollution | High | High |  |
| TypeScript | Sensitive Data Logging | High | High | Low |
| TypeScript | Clear-text Cookie | Medium | Medium |  |
| TypeScript | Client-exposed Cookie | Medium | Medium |  |
| TypeScript | Hardcoded Secret |  |  | Medium |
| TypeScript | Log Injection |  | Medium |  |
| TypeScript | Open Redirect | Medium | Medium | Medium |
| PHP | Cleartext Transmission |  |  | High |
| PHP | Code Injection |  |  | High |
| PHP | Command Injection |  |  | High |
| PHP | Debug Mode Enabled |  |  | High |
| PHP | Path Traversal |  |  | High |
| PHP | Sensitive Data Exposure |  |  | High |
| PHP | SQL Injection |  |  | High |
| PHP | Weak Cryptography |  |  | High |
| PHP | XML External Entity (XXE) |  |  | High |
| PHP | Cross-Site Scripting (XSS) |  |  | Medium |
| PHP | Insecure Deserialization |  |  | Medium |

## 6. Cross-tool agreement and review status

### 6.1 Detection overlap

Two different counts matter here and they must not be mixed up.

**By normalized record** — counting each CodeQL query suite and Semgrep as a
separate detecting source, 74 records break down as:

| Number of detecting sources | Records |
|---:|---:|
| 1 | 27 |
| 2 | 9 |
| 3 | 38 |
| **Total** | **74** |

**By project/vulnerability category** — treating all records for a given
project and vulnerability as one category, the 55 categories break down as:

| Reporting tool(s) | Categories |
|---|---:|
| CodeQL only | 11 |
| Semgrep only | 25 |
| Both CodeQL and Semgrep | 19 |
| **Total** | **55** |

The 38 records detected by all three sources (CodeQL default, CodeQL extended
and Semgrep) provide the strongest cross-tool agreement. However, agreement is
not proof of exploitability: tools can share similar rules, assumptions, or
taint models. Conversely, a finding reported by only one tool is not
necessarily a false positive.

### 6.2 Review status

| Review status | Records |
|---|---:|
| No false-positive concern recorded | 62 |
| Confirmed or marked as false positive/synthetic | 4 |
| Needs review | 3 |
| Mixed real and synthetic sources | 5 |
| **Total** | **74** |

Items requiring special review include:

- Java and Python CSRF findings caused by a Django rule applied to non-Django
  templates.
- Node.js and TypeScript missing-rate-limiting findings, which depend on
  deployment architecture.
- PHP findings that mix application code with synthetic test scripts.
- PHP cleartext-transmission and weak-cryptography findings marked as
  synthetic test-script results.

## 7. Priority triage recommendations

### Priority 1: Critical findings

Start with:

- Java insecure deserialization.
- Node.js command injection.
- Python command injection.
- Python server-side template injection.
- TypeScript code injection.
- TypeScript command injection.
- TypeScript server-side request forgery.

Confirm the source-to-sink path, determine whether attacker-controlled input
is reachable, and apply the appropriate allowlisting, parameterization,
escaping, sandboxing, or authorization control.

### Priority 2: Repeated High findings

Next, address categories repeated across scanners and projects:

- SQL injection
- Path traversal
- Cross-site scripting
- Command injection
- Insecure deserialization
- Sensitive data exposure
- Hardcoded secrets

Repeated detection by multiple scanners is useful for prioritization, but
duplicate tool reports should be merged into one remediation item per root
cause.

### Priority 3: Configuration and hardening findings

Review:

- Debug mode and verbose error output.
- Missing CSRF protection.
- Missing rate limiting.
- Cookie attributes and session lifetime.
- Container privileges and cloud-storage exposure.
- IAM least privilege and network ingress/egress.

These findings require deployment context and should be validated against the
actual runtime configuration.

## 8. Limitations and interpretation

1. The projects are intentionally vulnerable examples, so the results are not
   representative of a normal production codebase.
2. Raw SARIF counts include duplicate detections across scanners, query suites,
   rules, and locations.
3. `real_results.csv` is normalized data, not a direct count of exploitable
   vulnerabilities.
4. Severity labels were normalized for comparison and may differ from the
   original scanner severity, confidence, precision, or security-severity
   fields.
5. Some records are synthetic, infrastructure-oriented, heuristic, or
   deployment-dependent.
6. PHP has no CodeQL coverage because CodeQL has no PHP front end, so PHP
   results here come from Semgrep only and no cross-tool comparison is possible
   for that project.
7. Findings marked as false positives or requiring review must not be included
   in remediation metrics until manually confirmed.
8. A finding absent from one scanner does not demonstrate that the weakness is
   absent from the source code.
9. Semgrep's automatic ruleset (`--config auto`) may change over time, so exact
   raw counts are not reproducible across Semgrep versions.

## 9. Recommended next steps

1. Validate all Critical and High findings against their source paths.
2. Merge duplicate reports by root cause and source location.
3. Separate real application findings from synthetic test-script findings.
4. Resolve the CSRF and rate-limiting review items using application and
   deployment context.
5. Remediate confirmed injection, traversal, deserialization, XSS, and SSRF
   issues first.
6. Rerun the same scanner configurations after remediation.
7. Preserve the raw SARIF files and the normalized CSV as separate artifacts
   for reproducibility.
8. Record scanner versions, query suites, source revisions, and build
   commands for each future comparison.

## 10. Conclusion

The combined results show broad agreement on the most important
application-security weaknesses, especially injection, traversal,
deserialization, and cross-site scripting classes. CodeQL provides strong
language-specific taint and data-flow coverage for Java, JavaScript,
TypeScript, and Python. Semgrep provides broad multi-language and
configuration coverage, particularly for PHP and infrastructure-related
patterns.

The most reliable interpretation is not that the project contains 209
independent vulnerabilities. Instead, the scan produced 209 raw tool
detections, consolidated into 74 normalized records and 55 project-level
vulnerability categories in the detailed dataset. Manual confirmation and
deduplication are required before using the results as remediation counts.
