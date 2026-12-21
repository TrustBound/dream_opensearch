//// Example for the `client.send_request` doc.

import dream_opensearch/client.{type Client, type OpenSearchError, send_request}
import gleam/http.{Get}

pub fn get_user(
  opensearch: Client,
  index: String,
) -> Result(String, OpenSearchError) {
  send_request(opensearch, Get, "/" <> index <> "/_doc/123", "")
}
