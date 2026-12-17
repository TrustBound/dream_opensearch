//// Fixtures of the tests in `dream_opensearch/guide_managing_indexes_test.gleam`.

import dream_opensearch/client.{type Client}
import dream_opensearch/document
import fixtures/guide_output
import fixtures/opensearch_cluster
import fixtures/opensearch_test_server.{Respond}
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode
import gleam/json
import gleam/result
import gleam/string
import snippets/guide_managing_indexes_create
import snippets/guide_managing_indexes_maintain

/// The field of a response body that changes from run to run.
pub const varying_fields = ["took"]

pub fn client_for_body(body: String) -> Client {
  let server = opensearch_test_server.start(Respond(200, body))
  opensearch_cluster.client_for(opensearch_test_server.base_url(server))
}

pub fn load_two_books(
  opensearch: Client,
  index: String,
) -> Result(Nil, String) {
  let action = fn(id) {
    "{\"index\":{\"_index\":\"" <> index <> "\",\"_id\":\"" <> id <> "\"}}\n"
  }
  document.bulk(
    opensearch,
    action("1")
      <> "{\"title\":\"Programming Gleam\",\"author\":\"Jo Lee\",\"year\":2024,\"in_stock\":true}\n"
      <> action("2")
      <> "{\"title\":\"Gleam for Erlang Developers\",\"author\":\"Sam Park\",\"year\":2022,\"in_stock\":false}\n",
  )
  |> result.replace(Nil)
  |> opensearch_cluster.as_text
}

pub fn create_and_load(
  opensearch: Client,
  index: String,
) -> Result(Nil, String) {
  use Nil <- result.try(
    guide_managing_indexes_create.create_books_index(opensearch, index)
    |> opensearch_cluster.as_text,
  )
  use Nil <- result.try(load_two_books(opensearch, index))
  guide_managing_indexes_maintain.refresh_index(opensearch, index)
  |> opensearch_cluster.as_text
}

pub fn hit_total(body: String) -> Result(Int, String) {
  json.parse(body, decode.at(["hits", "total", "value"], decode.int))
  |> result.replace_error("Unexpected search response: " <> body)
}

/// `body` with its index UUID, which changes from run to run, written as
/// `<index UUID>`. A body with no `error.index_uuid` stays as it is.
fn without_index_uuid(body: String) -> String {
  case json.parse(body, decode.at(["error", "index_uuid"], decode.string)) {
    Ok(uuid) -> string.replace(body, uuid, "<index UUID>")
    Error(_) -> body
  }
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
  guide_output.stable_json(
    without_index_uuid(guide_output.file(name)),
    varying_fields,
  )
}
