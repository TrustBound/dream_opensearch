//// Fixtures of the tests in `dream_opensearch/readme_snippets_test.gleam`.

import dream_opensearch/document.{delete_index}
import fixtures/opensearch_cluster.{as_text, client, refresh}
import gleam/dynamic/decode.{at, list, string}
import gleam/json.{parse}
import gleam/result.{replace_error, try}
import snippets/readme_quick_start.{delete_alice, index_alice, search_for_alice}

/// Indexes, finds and deletes Alice in `users`, then deletes the index.
pub fn quick_start() -> Result(#(String, List(String), String), String) {
  let opensearch = client()
  let outcome = {
    use indexed <- try(index_alice(opensearch) |> as_text)
    use created <- try(result_field(indexed))
    use Nil <- try(refresh(opensearch, "users"))
    use found <- try(
      search_for_alice(opensearch)
      |> as_text,
    )
    use found_ids <- try(hit_ids(found))
    use deleted <- try(delete_alice(opensearch) |> as_text)
    use deleted_result <- try(result_field(deleted))
    Ok(#(created, found_ids, deleted_result))
  }
  use _ <- try(delete_index(opensearch, "users") |> as_text)
  outcome
}

fn hit_ids(body: String) -> Result(List(String), String) {
  parse(body, at(["hits", "hits"], list(at(["_id"], string))))
  |> replace_error("Unexpected search response: " <> body)
}

fn result_field(body: String) -> Result(String, String) {
  parse(body, at(["result"], string))
  |> replace_error("Unexpected response: " <> body)
}
