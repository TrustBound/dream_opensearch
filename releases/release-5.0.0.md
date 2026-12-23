# Dream OpenSearch 5.0.0 Release Notes

**Release Date:** not released yet

This release adds `client.opensearch_error_to_error`. It maps an `OpenSearchError` to `dream_errors.Error`, the error type that the Dream packages share. An app that uses several Dream packages can then handle their errors with one type.

Version 5 moves the client to the last argument and renames three client functions. The upgrade guide shows each change.

## Key Highlights

- **`client.opensearch_error_to_error`**: maps each `OpenSearchError` to `dream_errors.Error`, and keeps the `OpenSearchError` as the cause
- **New dependency**: `dream_errors`, a small package with the shared error type and no other dependency than `gleam_stdlib`

## What's New

### `client.opensearch_error_to_error`

`client.opensearch_error_to_error(error)` gives a `dream_errors.Error(OpenSearchError)`:

- `InvalidUrl` gives `Invalid`
- `Unavailable` gives `Unavailable`
- `TimedOut` gives `Timeout`
- `Rejected` with status 404 gives `NotFound`, and with status 409 gives `Conflict`
- Every other error gives `Failed`

The message is the text of `format_error`, for developers and logs. Every error keeps the `OpenSearchError` as the cause, `NotFound` too, so code can tell a missing index from a missing document by the body of the `Rejected` cause.

#### Read a document with the shared error <a href="https://github.com/TrustBound/dream_opensearch/blob/5.0.0/test/snippets/doc_client_to_error.gleam#L3-L17"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
import dream_errors.{type Error}
import dream_opensearch/client.{
  type Client, type OpenSearchError, opensearch_error_to_error, run_request,
}
import gleam/http.{Get}
import gleam/result.{map_error}

pub fn get_document(
  index: String,
  id: String,
  opensearch: Client,
) -> Result(String, Error(OpenSearchError)) {
  run_request(Get, "/" <> index <> "/_doc/" <> id, "", opensearch)
  |> map_error(opensearch_error_to_error)
}
```

## Testing

All 285 tests passed and covered 137 of 137 executable lines on a Mac13,1 running macOS with Gleam 1.19.2, OTP 29 and two local OpenSearch 2.19.1 nodes. The tests cover authentication, timeouts, malformed responses, wire encoding and the difference between a missing index and a missing document.

## Upgrading

After publication, set `dream_opensearch = ">= 5.0.0 and < 6.0.0"` and run `gleam deps update dream_opensearch`.

### Migration Guide

Read [Upgrading](../docs/guides/upgrading.md) for the call signatures. Move the client last in the six document operations. Replace `send_request` with `run_request` and move the client last there too. Replace `from_request` with `create_from_request` and `describe_error` with `format_error`. Update captures and callback types along with direct calls.

## Documentation

- [Dream OpenSearch 5.0.0 on HexDocs](https://hexdocs.pm/dream_opensearch/5.0.0/)
- [Handling errors](https://github.com/TrustBound/dream_opensearch/blob/5.0.0/docs/guides/handling-errors.md#the-shared-error-type)
- [Changelog](https://github.com/TrustBound/dream_opensearch/blob/5.0.0/CHANGELOG.md)

## Community

- [Discussions](https://github.com/TrustBound/dream/discussions)
- [Report Issues](https://github.com/TrustBound/dream_opensearch/issues)
- [Contributing Guide](https://github.com/TrustBound/dream_opensearch/blob/5.0.0/CONTRIBUTING.md)
