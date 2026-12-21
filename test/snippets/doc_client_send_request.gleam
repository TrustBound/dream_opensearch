//// Example for the `client.run_request` doc.

import dream_opensearch/client.{type Client, type OpenSearchError, run_request}
import gleam/http.{Get}

pub fn get_user(
  index: String,
  opensearch: Client,
) -> Result(String, OpenSearchError) {
  run_request(Get, "/" <> index <> "/_doc/123", "", opensearch)
}
