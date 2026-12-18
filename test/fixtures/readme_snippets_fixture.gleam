//// Fixtures of the tests in `dream_opensearch/readme_snippets_test.gleam`.

import dream_opensearch/document
import fixtures/opensearch_cluster
import gleam/dynamic/decode
import gleam/json
import gleam/result
import snippets/readme_quick_start

fn hit_ids(body: String) -> Result(List(String), String) {
  json.parse(
    body,
    decode.at(["hits", "hits"], decode.list(decode.at(["_id"], decode.string))),
  )
  |> result.replace_error("Unexpected search response: " <> body)
}

fn result_field(body: String) -> Result(String, String) {
  json.parse(body, decode.at(["result"], decode.string))
  |> result.replace_error("Unexpected response: " <> body)
}

/// Indexes, finds and deletes Alice in `users`, then deletes the index.
pub fn quick_start() -> Result(#(String, List(String), String), String) {
  let opensearch = opensearch_cluster.client()
  let outcome = {
    use indexed <- result.try(
      readme_quick_start.index_alice(opensearch) |> opensearch_cluster.as_text,
    )
    use created <- result.try(result_field(indexed))
    use Nil <- result.try(opensearch_cluster.refresh(opensearch, "users"))
    use found <- result.try(
      readme_quick_start.search_for_alice(opensearch)
      |> opensearch_cluster.as_text,
    )
    use found_ids <- result.try(hit_ids(found))
    use deleted <- result.try(
      readme_quick_start.delete_alice(opensearch) |> opensearch_cluster.as_text,
    )
    use deleted_result <- result.try(result_field(deleted))
    Ok(#(created, found_ids, deleted_result))
  }
  use _ <- result.try(
    document.delete_index(opensearch, "users") |> opensearch_cluster.as_text,
  )
  outcome
}
