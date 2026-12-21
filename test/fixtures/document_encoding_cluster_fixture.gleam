//// Fixtures of the tests in `dream_opensearch/document_encoding_cluster_test.gleam`.

import dream_opensearch/client.{type Client, Rejected, describe_error}
import dream_opensearch/document.{create_index, delete, search}
import fixtures/opensearch_cluster.{as_text, refresh, with_index}
import gleam/dynamic/decode.{at, list, subfield, success}
import gleam/json.{array, object, parse, to_string}
import gleam/result.{replace_error, try}

/// What happened to a document with the ID `id`.
pub type RoundTrip {
  RoundTrip(
    /// The `_id` of the hits of a search for exactly `id`.
    found_ids: List(String),
    /// The `result` of the delete of `id`.
    deleted: String,
    /// The `_id` of every document left after the delete.
    left_ids: List(String),
  )
}

/// Stores the documents `a` and `id`, searches for `id`, deletes `id`, and
/// lists the documents that are left.
pub fn round_trip(id: String) -> Result(RoundTrip, String) {
  use opensearch, index <- with_index("ids")
  use _ <- try(
    document.index(opensearch, index, "a", "{\"n\":1}")
    |> as_text,
  )
  use _ <- try(
    document.index(opensearch, index, id, "{\"n\":2}")
    |> as_text,
  )
  use Nil <- try(refresh(opensearch, index))
  use found_ids <- try(search_ids(opensearch, index, ids_query(id)))
  use deleted_body <- try(delete(opensearch, index, id) |> as_text)
  use deleted <- try(delete_result(deleted_body))
  use Nil <- try(refresh(opensearch, index))
  use left_ids <- try(search_ids(
    opensearch,
    index,
    "{\"query\":{\"match_all\":{}}}",
  ))
  Ok(RoundTrip(found_ids:, deleted:, left_ids:))
}

pub fn create_refused_index(name: String) -> Result(#(String, String), String) {
  case create_index(opensearch_cluster.client(), name, "{}") {
    Ok(body) -> Error("OpenSearch created the index: " <> body)
    Error(Rejected(body:, ..)) -> error_type_and_reason(body)
    Error(error) -> Error(describe_error(error))
  }
}

fn hit_ids(body: String) -> Result(List(String), String) {
  parse(body, at(["hits", "hits"], list(at(["_id"], decode.string))))
  |> replace_error("Unexpected search response: " <> body)
}

fn search_ids(
  opensearch: Client,
  index: String,
  query_json: String,
) -> Result(List(String), String) {
  use body <- try(search(opensearch, index, query_json) |> as_text)
  hit_ids(body)
}

fn ids_query(id: String) -> String {
  object([
    #(
      "query",
      object([
        #("ids", object([#("values", array([id], json.string))])),
      ]),
    ),
  ])
  |> to_string
}

fn delete_result(body: String) -> Result(String, String) {
  parse(body, at(["result"], decode.string))
  |> replace_error("Unexpected delete response: " <> body)
}

fn error_type_and_reason(body: String) -> Result(#(String, String), String) {
  let decoder = {
    use error_type <- subfield(["error", "type"], decode.string)
    use reason <- subfield(["error", "reason"], decode.string)
    success(#(error_type, reason))
  }
  parse(body, decoder)
  |> replace_error("Unexpected error body: " <> body)
}
