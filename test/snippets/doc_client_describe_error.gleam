//// Example for the `client.format_error` doc.

import dream_opensearch/client.{type Client, format_error, run_request}
import gleam/http.{Get}

pub fn health_line(opensearch: Client) -> String {
  case run_request(Get, "/_cluster/health", "", opensearch) {
    Ok(_body) -> "OpenSearch is healthy"
    Error(error) -> format_error(error)
  }
}
