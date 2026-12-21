//// Guide: Managing indexes, steps 1 and 2
////
//// Creates an index for books with settings and a strict mapping, and
//// creates it only when it is missing.

import dream_opensearch/client.{type Client, type OpenSearchError, Rejected}
import dream_opensearch/document.{create_index}
import gleam/dynamic/decode.{at}
import gleam/json.{type Json, int, object, parse, to_string}
import gleam/result.{replace, try_recover}

/// The settings and the mapping of an index for books.
pub fn books_index_body() -> String {
  object([
    #(
      "settings",
      object([
        #("number_of_shards", int(1)),
        #("number_of_replicas", int(1)),
      ]),
    ),
    #(
      "mappings",
      object([
        // Refuse documents with fields that the mapping does not name
        #("dynamic", json.string("strict")),
        #(
          "properties",
          object([
            #("title", field_type("text")),
            #("author", field_type("keyword")),
            #("year", field_type("integer")),
            #("in_stock", field_type("boolean")),
          ]),
        ),
      ]),
    ),
  ])
  |> to_string
}

/// Creates the index `index_name` for books.
pub fn create_books_index(
  index_name: String,
  opensearch: Client,
) -> Result(Nil, OpenSearchError) {
  create_index(index_name, books_index_body(), opensearch)
  |> replace(Nil)
}

/// Creates the index `index_name` for books, unless it already exists.
pub fn ensure_books_index(
  index_name: String,
  opensearch: Client,
) -> Result(Nil, OpenSearchError) {
  create_books_index(index_name, opensearch)
  |> try_recover(accept_existing)
}

fn field_type(name: String) -> Json {
  object([#("type", json.string(name))])
}

fn accept_existing(error: OpenSearchError) -> Result(Nil, OpenSearchError) {
  case error {
    Rejected(status: 400, body:) -> accept_existing_body(error, body)
    _ -> Error(error)
  }
}

fn accept_existing_body(
  error: OpenSearchError,
  body: String,
) -> Result(Nil, OpenSearchError) {
  // Keep the complete server rejection unless its body proves success.
  case
    parse(body, at(["error", "type"], decode.string))
    == Ok("resource_already_exists_exception")
  {
    True -> Ok(Nil)
    False -> Error(error)
  }
}
