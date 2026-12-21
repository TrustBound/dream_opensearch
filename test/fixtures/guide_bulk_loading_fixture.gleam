//// Fixtures of the tests in `dream_opensearch/guide_bulk_loading_test.gleam`.

import dream_opensearch/client.{type Client, send_request}
import dream_opensearch/document.{bulk}
import fixtures/guide_output.{lines, stable_body}
import fixtures/opensearch_cluster.{as_text, refresh, with_index}
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode.{at, int}
import gleam/http.{Get}
import gleam/json.{parse}
import gleam/list.{map}
import gleam/result.{replace_error, try}
import gleam/string.{inspect, join, repeat}
import snippets/guide_bulk_loading_books.{
  type Book, type FailedItem, Book, FailedItem, bulk_body,
}
import snippets/guide_managing_indexes_create

pub const programming_gleam =
  Book(id: "1", title: "Programming Gleam", author: "Jo Lee", year: 2024)

pub const gleam_for_erlang =
  Book(
    id: "2",
    title: "Gleam for Erlang Developers",
    author: "Sam Park",
    year: 2022,
  )

pub const far_future =
  Book(
    id: "3",
    title: "Notes from the Future",
    author: "Kim Ito",
    year: 3_000_000_000,
  )

/// The failed item that OpenSearch 2.19.1 returns for `far_future` in an
/// index with the mapping of the managing indexes guide.
pub const unparsable =
  FailedItem(
    id: "3",
    status: 400,
    error_type: "mapper_parsing_exception",
    reason: "failed to parse field [year] of type [integer] in document with id '3'. Preview of field's value: '3000000000'",
  )

/// A rejected item, as `retry_rejected` gets it. A cluster rejects
/// documents with status 429 only under load, so the tests cannot make one
/// happen. The reason is the start of the reason that OpenSearch writes.
pub const rejected =
  FailedItem(
    id: "2",
    status: 429,
    error_type: "es_rejected_execution_exception",
    reason: "rejected execution of coordinating operation",
  )

/// The field of a response body that changes from run to run.
pub const varying_fields = ["took"]

/// The number of documents in `index`, after a refresh.
pub fn count(opensearch: Client, index: String) -> Result(Int, String) {
  use Nil <- try(refresh(opensearch, index))
  use body <- try(
    send_request(opensearch, Get, "/" <> index <> "/_count", "")
    |> as_text,
  )
  parse(body, at(["count"], int))
  |> replace_error("Unexpected count response: " <> body)
}

pub fn create_books_index(
  opensearch: Client,
  index: String,
) -> Result(Nil, String) {
  guide_managing_indexes_create.create_books_index(opensearch, index)
  |> as_text
}

/// A book whose title alone is larger than the 1 MB limit of the node.
pub fn huge_book(id: String) -> Book {
  Book(id:, title: repeat("a", 1_100_000), author: "Kim Ito", year: 2024)
}

/// `failed` with the field labels of `FailedItem`, as the guide shows it.
pub fn labelled(failed: List(FailedItem)) -> String {
  lines("Ok([" <> join(map(failed, labelled_item), ", ") <> "])")
}

/// The stable fields of the answer to a bulk request with `books`, in a new
/// index with the mapping of the managing indexes guide.
pub fn bulk_answer(books: List(Book)) -> Result(Dynamic, String) {
  use opensearch, index <- with_index("books")
  use Nil <- try(create_books_index(opensearch, index))
  use body <- try(
    bulk(opensearch, bulk_body(index, books))
    |> as_text,
  )
  stable_body(body, index, "books", varying_fields)
}

fn labelled_item(item: FailedItem) -> String {
  "FailedItem(id: "
  <> inspect(item.id)
  <> ", status: "
  <> inspect(item.status)
  <> ", error_type: "
  <> inspect(item.error_type)
  <> ", reason: "
  <> inspect(item.reason)
  <> ")"
}
