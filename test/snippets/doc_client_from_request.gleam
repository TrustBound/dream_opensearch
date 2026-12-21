//// Example for the `client.from_request` doc.

import dream_http_client/client.{host, new, port, scheme, timeout} as http_client
import dream_http_client/recorder.{type Recorder}
import dream_opensearch/client.{type Client, from_request}
import gleam/http.{Http}

pub fn create_recorded_client(recorder: Recorder) -> Client {
  new()
  |> scheme(Http)
  |> host("localhost")
  |> port(9201)
  |> timeout(5000)
  |> http_client.recorder(recorder)
  |> from_request
}
