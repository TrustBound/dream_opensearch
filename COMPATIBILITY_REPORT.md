# Dependency Compatibility Analysis Report

**Project**: `.`
**Generated**: 2026-12-22
**Duration**: 5m 0s

## Summary

| Metric              | Value                         |
|---------------------|-------------------------------|
| Packages analyzed   | 9                             |
| Full range found    | 9                             |
| Partial range found | 0                             |
| No range found      | 0                             |
| Skipped             | 0                             |
| Versions tested     | 194                           |
| Versions skipped    | 0 (below theoretical minimum) |

## Test Configuration

**Test commands**:
  - `gleam test`

**Include dev dependencies**: Yes
**Excluded packages**: None
**Resolve only**: No

## Combination Test Result: PASSED

All discovered minimum versions work together!

**Resolved versions at minimums**:

| Package           | Version |
|-------------------|---------|
| dream_errors      | 2.0.0   |
| dream_http_client | 6.0.0   |
| dream_quality     | 1.0.0   |
| dream_snippets    | 1.0.0   |
| dream_standards   | 1.0.0   |
| dream_test        | 3.0.0   |
| gleam_http        | 4.3.0   |
| gleam_json        | 3.0.2   |
| gleam_stdlib      | 1.0.0   |

## Quick Wins

No quick wins identified - your version constraints are already optimal!

## Recommended gleam.toml

Keep the runtime and development requirements in their respective sections of `gleam.toml`.

### Runtime dependencies <a href="https://github.com/TrustBound/dream_opensearch/blob/5.0.0/gleam.toml#L21-L26"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```toml
[dependencies]
dream_errors = ">= 2.0.0 and < 3.0.0"
gleam_stdlib = ">= 1.0.0 and < 2.0.0"
gleam_json = ">= 3.0.2 and < 4.0.0"
gleam_http = ">= 4.3.0 and < 5.0.0"
dream_http_client = ">= 6.0.0 and < 7.0.0"
```

### Development dependencies <a href="https://github.com/TrustBound/dream_opensearch/blob/5.0.0/gleam.toml#L28-L32"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```toml
[dev-dependencies]
dream_test = ">= 3.0.0 and < 4.0.0"
dream_snippets = ">= 1.0.0 and < 2.0.0"
dream_quality = ">= 1.0.0 and < 2.0.0"
dream_standards = ">= 1.0.0 and < 2.0.0"
```

## Bottleneck Analysis

These dependencies have version constraints forced by other packages:

- **dream_errors**: Minimum >= 2.0.0 (forced by: dream_quality)
- **gleam_http**: Minimum >= 4.3.0 (forced by: dream_http_client)
- **gleam_json**: Minimum >= 3.0.2 (forced by: dream_test)
- **gleam_stdlib**: Minimum >= 1.0.0 (forced by: dream_errors, dream_http_client, dream_quality, dream_snippets, dream_standards)
- **dream_quality**: Minimum >= 1.0.0 (forced by: dream_standards)

## Full Compatibility Table

| Package           | Current Constraint   | Lowest | Highest | Available | Tested | Status |
|-------------------|----------------------|--------|---------|-----------|--------|--------|
| dream_errors      | >= 2.0.0 and < 3.0.0 | 2.0.0  | 2.0.0   | 2         | 2      | ✅      |
| dream_http_client | >= 6.0.0 and < 7.0.0 | 6.0.0  | 6.0.1   | 17        | 17     | ✅      |
| gleam_http        | >= 4.3.0 and < 5.0.0 | 4.3.0  | 4.5.0   | 36        | 36     | ✅      |
| gleam_json        | >= 2.0.0 and < 4.0.0 | 3.0.2  | 3.1.0   | 18        | 18     | ✅      |
| gleam_stdlib      | >= 1.0.0 and < 2.0.0 | 1.0.0  | 1.3.2   | 106       | 106    | ✅      |
| dream_quality     | 1.0.0                | 1.0.0  | 1.0.0   | 1         | 1      | ✅      |
| dream_snippets    | >= 1.0.0 and < 2.0.0 | 1.0.0  | 1.0.0   | 1         | 1      | ✅      |
| dream_standards   | 1.0.0                | 1.0.0  | 1.0.0   | 1         | 1      | ✅      |
| dream_test        | >= 3.0.0 and < 4.0.0 | 3.0.0  | 3.1.0   | 12        | 12     | ✅      |

## Resolved Dependencies at Boundaries



What other dependencies resolved to when each package was pinned at its boundaries:



### dream_errors

**At lowest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

### dream_http_client

**At lowest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.0
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

### gleam_http

**At lowest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.3.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

### gleam_json

**At lowest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.0.2
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

### gleam_stdlib

**At lowest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.0.0

**At highest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

### dream_quality

**At lowest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

### dream_snippets

**At lowest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

### dream_standards

**At lowest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

### dream_test

**At lowest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.0.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2

**At highest**:
  - dream_errors: 2.0.0
  - dream_http_client: 6.0.1
  - dream_quality: 1.0.0
  - dream_snippets: 1.0.0
  - dream_standards: 1.0.0
  - dream_test: 3.1.0
  - gleam_http: 4.5.0
  - gleam_json: 3.1.0
  - gleam_stdlib: 1.3.2



## Methodology

1. Parse `gleam.toml` to extract dependencies
2. Fetch available versions for each package from Hex.pm
3. Build constraint matrix to identify theoretical minimum versions
4. For each package, use binary search to find:
   - **Lowest compatible**: Start from theoretical minimum, search upward
   - **Highest compatible**: Start from newest version, search downward
5. For each version tested:
   - Pin the package to that exact version (`== X.Y.Z`)
   - Open all other packages to `>= 0.0.0`
   - Run `gleam deps download` to verify resolution
   - Run configured test commands
6. Test all discovered minimums together (combination test)
7. Generate reports