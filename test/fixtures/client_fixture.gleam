//// Fixtures of the tests in `dream_opensearch/client_test.gleam`.

import dream_http_client/client.{type ClientRequest, host, new, scheme} as http_client
import dream_opensearch/client.{type Client, send_request}
import dream_opensearch/document.{create_index, delete_index, index}
import fixtures/opensearch_cluster.{as_text}
import fixtures/opensearch_test_server.{type TestServer}
import gleam/dynamic/decode.{at, bool, string}
import gleam/http.{Get, Http}
import gleam/json.{parse}
import gleam/result.{replace_error, try}

/// The recordings of the recorded round trip. Record them again with
/// `RECORD_OPENSEARCH=true gleam test`, with the cluster of
/// `docker-compose.yml` running.
pub const recordings_directory = "test/recordings/client_round_trip"

/// The index of the recorded round trip. The recordings hold its name, so
/// it is the same in every run.
pub const recorded_index = "recorded_books"

/// A base request for the local test server `server`.
pub fn local_base(server: TestServer) -> ClientRequest {
  new()
  |> scheme(Http)
  |> host("127.0.0.1")
  |> http_client.port(opensearch_test_server.port(server))
}

/// Creates the index, indexes one book, gets it and deletes the index.
/// Returns the `result` of the index answer, the title of the book and the
/// `acknowledged` of the delete answer.
pub fn recorded_round_trip(
  opensearch: Client,
) -> Result(#(String, String, Bool), String) {
  use _ <- try(
    create_index(opensearch, recorded_index, "{}")
    |> as_text,
  )
  use indexed <- try(
    index(opensearch, recorded_index, "1", "{\"title\":\"Programming Gleam\"}")
    |> as_text,
  )
  use fetched <- try(
    send_request(opensearch, Get, "/" <> recorded_index <> "/_doc/1", "")
    |> as_text,
  )
  use deleted <- try(
    delete_index(opensearch, recorded_index)
    |> as_text,
  )
  use outcome <- try(
    parse(indexed, at(["result"], string))
    |> replace_error("Unexpected index answer: " <> indexed),
  )
  use title <- try(
    parse(fetched, at(["_source", "title"], string))
    |> replace_error("Unexpected document: " <> fetched),
  )
  use acknowledged <- try(
    parse(deleted, at(["acknowledged"], bool))
    |> replace_error("Unexpected delete answer: " <> deleted),
  )
  Ok(#(outcome, title, acknowledged))
}
