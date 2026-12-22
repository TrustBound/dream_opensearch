# Constraint Matrix Analysis

## What Each Package Requires

This table shows the version constraints each package places on shared dependencies.

| Package (version)             | dream_errors | dream_http_client | gleam_http | gleam_json | gleam_stdlib | dream_quality | dream_snippets | dream_standards | dream_test |
|-------------------------------|--------------|-------------------|------------|------------|--------------|---------------|----------------|-----------------|------------|
| dream_errors (2.0.0)          | -            | -                 | -          | -          | >= 1.0.0     | -             | -              | -               | -          |
| dream_http_client (6.0.0)     | -            | -                 | >= 4.3.0   | >= 3.0.1   | >= 1.0.0     | -             | -              | -               | -          |
| gleam_http (4.3.0)            | -            | -                 | -          | -          | >= 0.45.0    | -             | -              | -               | -          |
| gleam_json (3.1.0)            | -            | -                 | -          | -          | >= 0.51.0    | -             | -              | -               | -          |
| gleam_stdlib (1.0.5)          | -            | -                 | -          | -          | -            | -             | -              | -               | -          |
| dream_quality (1.0.0) [dev]   | >= 2.0.0     | -                 | -          | >= 3.0.0   | >= 1.0.0     | -             | -              | -               | -          |
| dream_snippets (1.0.0) [dev]  | -            | -                 | -          | -          | >= 1.0.0     | -             | -              | -               | -          |
| dream_standards (1.0.0) [dev] | -            | -                 | -          | -          | >= 1.0.0     | >= 1.0.0      | -              | -               | -          |
| dream_test (3.0.0) [dev]      | -            | -                 | -          | >= 3.0.2   | >= 0.60.0    | -             | -              | -               | -          |

## Bottleneck Analysis

These packages are forcing the highest minimum versions:

- **dream_errors**: Minimum >= 2.0.0 (forced by: dream_quality)
- **gleam_http**: Minimum >= 4.3.0 (forced by: dream_http_client)
- **gleam_json**: Minimum >= 3.0.2 (forced by: dream_test)
- **gleam_stdlib**: Minimum >= 1.0.0 (forced by: dream_errors, dream_http_client, dream_quality, dream_snippets, dream_standards)
- **dream_quality**: Minimum >= 1.0.0 (forced by: dream_standards)



## Interpretation

- If you want to support older versions of a dependency, you need to also
  support older versions of the packages that force it higher.
- Packages marked with `-` don't have a direct dependency on that column's package.
- Packages marked with `[dev]` are dev-dependencies.