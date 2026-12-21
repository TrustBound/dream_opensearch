//// Example for the `client.describe_error` doc.

import dream_opensearch/client.{type Client, describe_error, send_request}
import gleam/http.{Get}

pub fn health_line(opensearch: Client) -> String {
  case send_request(opensearch, Get, "/_cluster/health", "") {
    Ok(_body) -> "OpenSearch is healthy"
    Error(error) -> describe_error(error)
  }
}
