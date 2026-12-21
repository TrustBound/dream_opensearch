//// Fixtures of the tests in `dream_opensearch/guide_handling_errors_test.gleam`.

import dream_opensearch/client.{
  type Client, type OpenSearchError, opensearch_error_to_error, send_request,
}
import dream_opensearch/document.{search}
import fixtures/guide_output.{lines}
import fixtures/opensearch_cluster
import fixtures/opensearch_test_server.{type Reply, base_url, start}
import gleam/http.{Get}
import gleam/string.{inspect}
import snippets/guide_handling_errors_classify.{type ErrorDetails, ErrorDetails}
import snippets/guide_handling_errors_not_found.{is_missing_index}

pub fn labelled(details: Result(ErrorDetails, Nil)) -> String {
  case details {
    Ok(ErrorDetails(error_type:, reason:)) ->
      "Ok(ErrorDetails(error_type: "
      <> inspect(error_type)
      <> ", reason: "
      <> inspect(reason)
      <> "))"
    Error(Nil) -> "Error(Nil)"
  }
  |> lines
}

/// Reads document 9 of `index`, which does not exist, and tells whether the
/// shared error of the answer is a missing index.
pub fn is_missing_index_on_read(
  opensearch: Client,
  index: String,
) -> Result(Bool, String) {
  case send_request(opensearch, Get, "/" <> index <> "/_doc/9", "") {
    Ok(body) -> Error("Expected no document, got " <> body)
    Error(error) -> Ok(is_missing_index(opensearch_error_to_error(error)))
  }
}

pub fn client_for(reply: Reply) -> Client {
  let server = start(reply)
  opensearch_cluster.client_for(base_url(server))
}

pub fn search_books(opensearch: Client) -> Result(String, OpenSearchError) {
  search(opensearch, "books", "{}")
}
