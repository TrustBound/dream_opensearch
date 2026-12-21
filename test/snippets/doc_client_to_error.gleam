//// Example for the `client.opensearch_error_to_error` doc.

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
