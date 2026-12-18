//// Fixtures of the tests in `dream_opensearch/document_encoding_test.gleam`.

import dream_opensearch/client.{type Client}
import fixtures/opensearch_cluster
import fixtures/opensearch_test_server.{type TestServer, Respond}
import gleam/result

pub fn serve() -> #(TestServer, Client) {
  let server = opensearch_test_server.start(Respond(200, "{}"))
  #(
    server,
    opensearch_cluster.client_for(opensearch_test_server.base_url(server)),
  )
}

pub fn request_line(server: TestServer) -> Result(#(String, String), Nil) {
  opensearch_test_server.await_request(server)
  |> result.map(opensearch_test_server.request_line)
}
