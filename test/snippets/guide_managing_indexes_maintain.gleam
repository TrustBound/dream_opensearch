//// Guide: Managing indexes, steps 3 to 5
////
//// Calls the index APIs that the `document` module does not cover, with
//// `client.run_request`, and deletes an index.

import dream_opensearch/client.{
  type Client, type OpenSearchError, Rejected, format_error, run_request,
}
import dream_opensearch/document.{delete_index}
import gleam/dynamic/decode.{at, int}
import gleam/http.{Get, Post}
import gleam/json.{object, parse, string, to_string}
import gleam/result.{map_error, replace, replace_error, try}

/// Tells whether the index `index_name` exists.
pub fn index_exists(
  index_name: String,
  opensearch: Client,
) -> Result(Bool, OpenSearchError) {
  case run_request(Get, "/" <> index_name, "", opensearch) {
    Ok(_) -> Ok(True)
    Error(Rejected(status: 404, ..)) -> Ok(False)
    Error(error) -> Error(error)
  }
}

/// Makes the documents indexed so far visible to search.
pub fn refresh_index(
  index_name: String,
  opensearch: Client,
) -> Result(Nil, OpenSearchError) {
  run_request(Post, "/" <> index_name <> "/_refresh", "", opensearch)
  |> replace(Nil)
}

/// Counts the documents in the index `index_name`.
pub fn count_documents(
  index_name: String,
  opensearch: Client,
) -> Result(Int, String) {
  use body <- try(
    run_request(Get, "/" <> index_name <> "/_count", "", opensearch)
    |> map_error(format_error),
  )
  parse(body, at(["count"], int))
  |> replace_error("Unexpected count response: " <> body)
}

/// Copies every document of `source` into `destination`. Returns how many
/// documents OpenSearch created.
pub fn copy_index(
  source: String,
  destination: String,
  opensearch: Client,
) -> Result(Int, String) {
  let body =
    object([
      #("source", object([#("index", string(source))])),
      #("dest", object([#("index", string(destination))])),
    ])
    |> to_string
  use response <- try(
    run_request(Post, "/_reindex", body, opensearch)
    |> map_error(format_error),
  )
  parse(response, at(["created"], int))
  |> replace_error("Unexpected reindex response: " <> response)
}

/// Deletes the index `index_name`. An index that is not there is not an
/// error.
pub fn delete_index_if_present(
  index_name: String,
  opensearch: Client,
) -> Result(Nil, OpenSearchError) {
  case delete_index(index_name, opensearch) {
    Ok(_) -> Ok(Nil)
    Error(Rejected(status: 404, ..)) -> Ok(Nil)
    Error(error) -> Error(error)
  }
}
