//// Fixtures of the tests in `dream_opensearch/guide_managing_indexes_test.gleam`.

import dream_opensearch/client.{type Client}
import dream_opensearch/document.{bulk}
import fixtures/guide_output.{file, stable_json}
import fixtures/opensearch_cluster.{as_text, client_for}
import fixtures/opensearch_test_server.{Respond, base_url, start}
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode.{at, int}
import gleam/json.{parse}
import gleam/result.{map, replace_error, try, unwrap}
import gleam/string
import snippets/guide_managing_indexes_create.{create_books_index}
import snippets/guide_managing_indexes_maintain.{refresh_index}

/// The field of a response body that changes from run to run.
pub const varying_fields = ["took"]

pub fn client_for_body(body: String) -> Client {
  let server = start(Respond(200, body))
  client_for(base_url(server))
}

pub fn load_two_books(
  index: String,
  opensearch: Client,
) -> Result(Nil, String) {
  let action = fn(id) {
    "{\"index\":{\"_index\":\"" <> index <> "\",\"_id\":\"" <> id <> "\"}}\n"
  }
  bulk(
    action("1")
      <> "{\"title\":\"Programming Gleam\",\"author\":\"Jo Lee\",\"year\":2024,\"in_stock\":true}\n"
      <> action("2")
      <> "{\"title\":\"Gleam for Erlang Developers\",\"author\":\"Sam Park\",\"year\":2022,\"in_stock\":false}\n",
    opensearch,
  )
  |> result.replace(Nil)
  |> as_text
}

pub fn create_and_load(
  index: String,
  opensearch: Client,
) -> Result(Nil, String) {
  use Nil <- try(
    create_books_index(index, opensearch)
    |> as_text,
  )
  use Nil <- try(load_two_books(index, opensearch))
  refresh_index(index, opensearch)
  |> as_text
}

pub fn hit_total(body: String) -> Result(Int, String) {
  parse(body, at(["hits", "total", "value"], int))
  |> replace_error("Unexpected search response: " <> body)
}

/// The stable fields of a body from the index `index` of a test.
pub fn stable_body(body: String, index: String) -> Result(Dynamic, String) {
  guide_output.stable_body(
    without_index_uuid(body),
    index,
    "books",
    varying_fields,
  )
}

/// The stable fields of the output file `name`.
pub fn stable_file(name: String) -> Result(Dynamic, String) {
  stable_json(without_index_uuid(file(name)), varying_fields)
}

/// `body` with its index UUID, which changes from run to run, written as
/// `<index UUID>`. A body with no `error.index_uuid` stays as it is.
fn without_index_uuid(body: String) -> String {
  // Only redact a known UUID. Return all original bytes for any other
  // response so the JSON assertion still diagnoses a malformed body.
  parse(body, at(["error", "index_uuid"], decode.string))
  |> map(string.replace(body, _, "<index UUID>"))
  |> unwrap(body)
}
