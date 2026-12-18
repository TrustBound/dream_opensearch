//// Fixtures of the tests in `dream_opensearch/document_encoding_cluster_test.gleam`.

import dream_opensearch/client.{type Client}
import dream_opensearch/document
import fixtures/opensearch_cluster
import gleam/dynamic/decode
import gleam/json
import gleam/result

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

fn hit_ids(body: String) -> Result(List(String), String) {
  json.parse(
    body,
    decode.at(["hits", "hits"], decode.list(decode.at(["_id"], decode.string))),
  )
  |> result.replace_error("Unexpected search response: " <> body)
}

fn search_ids(
  opensearch: Client,
  index: String,
  query_json: String,
) -> Result(List(String), String) {
  use body <- result.try(
    document.search(opensearch, index, query_json) |> opensearch_cluster.as_text,
  )
  hit_ids(body)
}

fn ids_query(id: String) -> String {
  json.object([
    #(
      "query",
      json.object([
        #("ids", json.object([#("values", json.array([id], json.string))])),
      ]),
    ),
  ])
  |> json.to_string
}

fn delete_result(body: String) -> Result(String, String) {
  json.parse(body, decode.at(["result"], decode.string))
  |> result.replace_error("Unexpected delete response: " <> body)
}

/// Stores the documents `a` and `id`, searches for `id`, deletes `id`, and
/// lists the documents that are left.
pub fn round_trip(id: String) -> Result(RoundTrip, String) {
  use opensearch, index <- opensearch_cluster.with_index("ids")
  use _ <- result.try(
    document.index(opensearch, index, "a", "{\"n\":1}")
    |> opensearch_cluster.as_text,
  )
  use _ <- result.try(
    document.index(opensearch, index, id, "{\"n\":2}")
    |> opensearch_cluster.as_text,
  )
  use Nil <- result.try(opensearch_cluster.refresh(opensearch, index))
  use found_ids <- result.try(search_ids(opensearch, index, ids_query(id)))
  use deleted_body <- result.try(
    document.delete(opensearch, index, id) |> opensearch_cluster.as_text,
  )
  use deleted <- result.try(delete_result(deleted_body))
  use Nil <- result.try(opensearch_cluster.refresh(opensearch, index))
  use left_ids <- result.try(search_ids(
    opensearch,
    index,
    "{\"query\":{\"match_all\":{}}}",
  ))
  Ok(RoundTrip(found_ids:, deleted:, left_ids:))
}

fn error_type_and_reason(body: String) -> Result(#(String, String), String) {
  let decoder = {
    use error_type <- decode.subfield(["error", "type"], decode.string)
    use reason <- decode.subfield(["error", "reason"], decode.string)
    decode.success(#(error_type, reason))
  }
  json.parse(body, decoder)
  |> result.replace_error("Unexpected error body: " <> body)
}

pub fn create_refused_index(name: String) -> Result(#(String, String), String) {
  case document.create_index(opensearch_cluster.client(), name, "{}") {
    Ok(body) -> Error("OpenSearch created the index: " <> body)
    Error(client.Rejected(body:, ..)) -> error_type_and_reason(body)
    Error(error) -> Error(client.describe_error(error))
  }
}
