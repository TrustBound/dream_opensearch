//// Guide: Loading documents in bulk, steps 1 to 5
////
//// Loads books into an index with the bulk API, finds the books
//// that failed, loads in batches and retries the rejected ones.

import dream_opensearch/client.{type Client, describe_error}
import dream_opensearch/document.{bulk}
import gleam/dynamic/decode.{
  type Decoder, at, field, one_of, optional_field, success,
}
import gleam/json.{type Json, object, parse, to_string}
import gleam/list.{
  append, contains, filter, flat_map, partition, sized_chunk, try_fold,
}
import gleam/option.{type Option, None, Some, values}
import gleam/result.{map_error, replace_error, try}
import gleam/string.{concat}

pub type Book {
  Book(id: String, title: String, author: String, year: Int)
}

pub type FailedItem {
  FailedItem(id: String, status: Int, error_type: String, reason: String)
}

/// Builds the bulk body: an action line and a document line for each book,
/// each line ended by a newline.
pub fn bulk_body(index: String, books: List(Book)) -> String {
  books
  |> flat_map(book_lines(index, _))
  |> list.map(fn(line) { to_string(line) <> "\n" })
  |> concat
}

/// Loads `books` in one bulk request. Returns the books that failed.
pub fn load_books(
  opensearch: Client,
  index: String,
  books: List(Book),
) -> Result(List(FailedItem), String) {
  use body <- try(
    bulk(opensearch, bulk_body(index, books))
    |> map_error(describe_error),
  )
  failed_items(body)
}

/// Reads the failed items out of the body of a bulk response.
pub fn failed_items(body: String) -> Result(List(FailedItem), String) {
  parse(body, at(["items"], decode.list(item_decoder())))
  |> result.map(values)
  |> replace_error("Unexpected bulk response: " <> body)
}

/// Loads `books` with one bulk request for each `batch_size` books. Stops at
/// the first request that fails as a whole.
pub fn load_in_batches(
  opensearch: Client,
  index: String,
  books: List(Book),
  batch_size: Int,
) -> Result(List(FailedItem), String) {
  books
  |> sized_chunk(batch_size)
  |> try_fold([], fn(failed, batch) {
    use batch_failed <- result.map(load_books(opensearch, index, batch))
    append(failed, batch_failed)
  })
}

/// Loads once more the books that OpenSearch rejected with status 429
/// (too many requests). Returns the books that still failed.
pub fn retry_rejected(
  opensearch: Client,
  index: String,
  books: List(Book),
  failed: List(FailedItem),
) -> Result(List(FailedItem), String) {
  let #(rejected, permanent) =
    partition(failed, fn(item) { item.status == 429 })
  let rejected_ids = list.map(rejected, fn(item) { item.id })
  case filter(books, fn(book) { contains(rejected_ids, book.id) }) {
    [] -> Ok(permanent)
    retry -> {
      use still_failed <- result.map(load_books(opensearch, index, retry))
      append(permanent, still_failed)
    }
  }
}

fn book_lines(index: String, book: Book) -> List(Json) {
  let action =
    object([
      #(
        "index",
        object([
          #("_index", json.string(index)),
          #("_id", json.string(book.id)),
        ]),
      ),
    ])
  let source =
    object([
      #("title", json.string(book.title)),
      #("author", json.string(book.author)),
      #("year", json.int(book.year)),
    ])
  [action, source]
}

// Each item has one key: the action of its line in the request
fn item_decoder() -> Decoder(Option(FailedItem)) {
  one_of(at(["index"], outcome_decoder()), [
    at(["create"], outcome_decoder()),
    at(["update"], outcome_decoder()),
    at(["delete"], outcome_decoder()),
  ])
}

fn outcome_decoder() -> Decoder(Option(FailedItem)) {
  use id <- field("_id", decode.string)
  use status <- field("status", decode.int)
  use error <- optional_field("error", None, decode.map(error_decoder(), Some))
  success(
    option.map(error, fn(error) {
      let #(error_type, reason) = error
      FailedItem(id:, status:, error_type:, reason:)
    }),
  )
}

fn error_decoder() -> Decoder(#(String, String)) {
  use error_type <- field("type", decode.string)
  use reason <- field("reason", decode.string)
  success(#(error_type, reason))
}
