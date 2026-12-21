//// Guide: Managing indexes, steps 3 to 5
////
//// Calls the index APIs that the `document` module does not cover, with
//// `client.send_request`, and deletes an index.

import dream_opensearch/client.{
  type Client, type OpenSearchError, Rejected, describe_error, send_request,
}
import dream_opensearch/document.{delete_index}
import gleam/dynamic/decode.{at, int}
import gleam/http.{Get, Post}
import gleam/json.{object, parse, string, to_string}
import gleam/result.{map_error, replace, replace_error, try}

/// Tells whether the index `index_name` exists.
pub fn index_exists(
  opensearch: Client,
  index_name: String,
) -> Result(Bool, OpenSearchError) {
  case send_request(opensearch, Get, "/" <> index_name, "") {
    Ok(_) -> Ok(True)
    Error(Rejected(status: 404, ..)) -> Ok(False)
    Error(error) -> Error(error)
  }
}

/// Makes the documents indexed so far visible to search.
pub fn refresh_index(
  opensearch: Client,
  index_name: String,
) -> Result(Nil, OpenSearchError) {
  send_request(opensearch, Post, "/" <> index_name <> "/_refresh", "")
  |> replace(Nil)
}

/// Counts the documents in the index `index_name`.
pub fn count_documents(
  opensearch: Client,
  index_name: String,
) -> Result(Int, String) {
  use body <- try(
    send_request(opensearch, Get, "/" <> index_name <> "/_count", "")
    |> map_error(describe_error),
  )
  parse(body, at(["count"], int))
  |> replace_error("Unexpected count response: " <> body)
}

/// Copies every document of `source` into `destination`. Returns how many
/// documents OpenSearch created.
pub fn copy_index(
  opensearch: Client,
  source: String,
  destination: String,
) -> Result(Int, String) {
  let body =
    object([
      #("source", object([#("index", string(source))])),
      #("dest", object([#("index", string(destination))])),
    ])
    |> to_string
  use response <- try(
    send_request(opensearch, Post, "/_reindex", body)
    |> map_error(describe_error),
  )
  parse(response, at(["created"], int))
  |> replace_error("Unexpected reindex response: " <> response)
}

/// Deletes the index `index_name`. An index that is not there is not an
/// error.
pub fn delete_index_if_present(
  opensearch: Client,
  index_name: String,
) -> Result(Nil, OpenSearchError) {
  case delete_index(opensearch, index_name) {
    Ok(_) -> Ok(Nil)
    Error(Rejected(status: 404, ..)) -> Ok(Nil)
    Error(error) -> Error(error)
  }
}
