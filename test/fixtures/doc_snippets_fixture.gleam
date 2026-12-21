//// Fixtures of the tests in `dream_opensearch/doc_snippets_test.gleam`.

import dream_opensearch/client.{type Client, type OpenSearchError, send_request}
import dream_opensearch/document
import fixtures/opensearch_cluster.{as_text, refresh, with_index}
import gleam/dynamic/decode.{at}
import gleam/http.{Get}
import gleam/json.{parse}
import gleam/list.{sort, try_map}
import gleam/result.{map, replace_error, try}
import gleam/string.{compare}

/// Runs `search` on a new index with `documents`, and returns the IDs of the
/// hits, sorted.
pub fn found_ids(
  prefix: String,
  documents: List(#(String, String)),
  search: fn(Client, String) -> Result(String, OpenSearchError),
) -> Result(List(String), String) {
  use opensearch, index <- with_index(prefix)
  use Nil <- try(load(opensearch, index, documents))
  use body <- try(search(opensearch, index) |> as_text)
  parse(body, at(["hits", "hits"], decode.list(at(["_id"], decode.string))))
  |> map(sort(_, compare))
  |> replace_error("Unexpected search response: " <> body)
}

/// The value of the field `field` in the `_source` of document 123 of
/// `index`.
pub fn stored_field(
  opensearch: Client,
  index: String,
  field: String,
) -> Result(String, String) {
  use body <- try(
    send_request(opensearch, Get, "/" <> index <> "/_doc/123", "")
    |> as_text,
  )
  parse(body, at(["_source", field], decode.string))
  |> replace_error("Unexpected document: " <> body)
}

/// The `result` field of an index or delete response.
pub fn result_field(body: String) -> Result(String, String) {
  parse(body, at(["result"], decode.string))
  |> replace_error("Unexpected response: " <> body)
}

/// Alice, active, and Bob, inactive, as users 1 and 2.
pub const users = [
  #(
    "1",
    "{\"name\":\"Alice\",\"email\":\"alice@example.com\",\"status\":\"active\"}",
  ),
  #(
    "2",
    "{\"name\":\"Bob\",\"email\":\"bob@example.com\",\"status\":\"inactive\"}",
  ),
]

/// Three products, at the prices 5, 50 and 500.
pub const products = [
  #("1", "{\"name\":\"Pen\",\"price\":5}"),
  #("2", "{\"name\":\"Lamp\",\"price\":50}"),
  #("3", "{\"name\":\"Desk\",\"price\":500}"),
]

/// Indexes each `#(id, json)` of `documents` in `index`, then refreshes it.
fn load(
  opensearch: Client,
  index: String,
  documents: List(#(String, String)),
) -> Result(Nil, String) {
  use _ <- try(
    try_map(documents, fn(entry) {
      document.index(opensearch, index, entry.0, entry.1)
    })
    |> as_text,
  )
  refresh(opensearch, index)
}
