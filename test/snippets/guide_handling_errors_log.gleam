//// Guide: Handling errors, step 4
////
//// Writes a log line for a failed request, with the cluster address but
//// without the user name and password.

import dream_http_client/client.{get_host, get_port, get_scheme} as _
import dream_opensearch/client.{
  type Client, type OpenSearchError, base_request, describe_error,
}
import gleam/http.{scheme_to_string}
import gleam/int.{to_string}
import gleam/option.{None, Some}

/// The scheme, the host and the port of `opensearch`. The base request
/// keeps the password only in its `authorization` header, so this has none.
pub fn address(opensearch: Client) -> String {
  let base = base_request(opensearch)
  let port = case get_port(base) {
    Some(port) -> ":" <> to_string(port)
    None -> ""
  }
  scheme_to_string(get_scheme(base)) <> "://" <> get_host(base) <> port
}

pub fn failure_line(opensearch: Client, error: OpenSearchError) -> String {
  "OpenSearch request to "
  <> address(opensearch)
  <> " failed: "
  <> describe_error(error)
}
