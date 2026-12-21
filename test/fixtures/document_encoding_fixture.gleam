//// Fixtures of the tests in `dream_opensearch/document_encoding_test.gleam`.

import dream_opensearch/client.{type Client}
import fixtures/opensearch_cluster.{client_for}
import fixtures/opensearch_test_server.{
  type TestServer, Respond, await_request, base_url, start,
}
import gleam/result.{map}

pub fn serve() -> #(TestServer, Client) {
  let server = start(Respond(200, "{}"))
  #(server, client_for(base_url(server)))
}

pub fn request_line(server: TestServer) -> Result(#(String, String), Nil) {
  await_request(server)
  |> map(opensearch_test_server.request_line)
}
