//// Guide: Handling errors, step 5
////
//// Makes a client with a timeout of its own.

import dream_http_client/client.{new, scheme, timeout} as http_client
import dream_opensearch/client.{type Client, create_from_request}
import gleam/http.{Http}

/// A client for the cluster at `host` and `port` that waits at most
/// `timeout_ms` for each answer.
pub fn client_with_timeout(host: String, port: Int, timeout_ms: Int) -> Client {
  new()
  |> scheme(Http)
  |> http_client.host(host)
  |> http_client.port(port)
  |> timeout(timeout_ms)
  |> create_from_request
}
