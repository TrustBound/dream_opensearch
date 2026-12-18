//// Fixtures of the tests in `dream_opensearch/guide_searching_test.gleam`.

import dream_opensearch/client.{type Client}
import dream_opensearch/document
import fixtures/guide_output
import fixtures/opensearch_cluster
import fixtures/opensearch_test_server.{Respond}
import gleam/list
import gleam/result
import gleam/string
import snippets/guide_managing_indexes_create
import snippets/guide_searching_books.{
  type Book, type SearchResult, Book, SearchResult,
}

pub const programming_gleam =
  Book(
    id: "1",
    title: "Programming Gleam",
    author: "Jo Lee",
    year: 2024,
    in_stock: True,
  )

pub const gleam_for_erlang =
  Book(
    id: "2",
    title: "Gleam for Erlang Developers",
    author: "Sam Park",
    year: 2022,
    in_stock: False,
  )

pub const learning_erlang =
  Book(
    id: "3",
    title: "Learning Erlang",
    author: "Jo Lee",
    year: 2019,
    in_stock: True,
  )

/// The fields of a response body that change from run to run.
pub const varying_fields = ["took", "max_score", "_score"]

/// An empty search response, for the local test server.
pub const no_hits = "{\"hits\":{\"total\":{\"value\":0},\"hits\":[]}}"

fn books_ndjson(index: String) -> String {
  let action = fn(id) {
    "{\"index\":{\"_index\":\"" <> index <> "\",\"_id\":\"" <> id <> "\"}}\n"
  }
  action("1")
  <> "{\"title\":\"Programming Gleam\",\"author\":\"Jo Lee\",\"year\":2024,\"in_stock\":true}\n"
  <> action("2")
  <> "{\"title\":\"Gleam for Erlang Developers\",\"author\":\"Sam Park\",\"year\":2022,\"in_stock\":false}\n"
  <> action("3")
  <> "{\"title\":\"Learning Erlang\",\"author\":\"Jo Lee\",\"year\":2019,\"in_stock\":true}\n"
}

/// Runs `search` on a new index that holds the three books.
pub fn with_books(
  search: fn(Client, String) -> Result(value, String),
) -> Result(Result(value, String), String) {
  use opensearch, index <- opensearch_cluster.with_index("books")
  use Nil <- result.try(
    guide_managing_indexes_create.create_books_index(opensearch, index)
    |> opensearch_cluster.as_text,
  )
  use _ <- result.try(
    document.bulk(opensearch, books_ndjson(index)) |> opensearch_cluster.as_text,
  )
  use Nil <- result.try(opensearch_cluster.refresh(opensearch, index))
  Ok(search(opensearch, index))
}

/// The request that `search` sends, as the guide shows a request. The
/// local test server answers it with no hits.
pub fn sent_request(
  search: fn(Client) -> Result(SearchResult, String),
) -> Result(String, Nil) {
  let server = opensearch_test_server.start(Respond(200, no_hits))
  let _found =
    search(
      opensearch_cluster.client_for(opensearch_test_server.base_url(server)),
    )
  use request <- result.map(opensearch_test_server.await_request(server))
  guide_output.request(request.method, request.target, request.body)
}

/// `found` with the field labels of `SearchResult` and `Book`, as the guide
/// shows it.
pub fn labelled(found: Result(SearchResult, String)) -> String {
  case found {
    Ok(SearchResult(total:, books:)) ->
      "Ok(SearchResult(total: "
      <> string.inspect(total)
      <> ", books: ["
      <> string.join(list.map(books, labelled_book), ", ")
      <> "]))"
    Error(message) -> "Error(" <> string.inspect(message) <> ")"
  }
  |> guide_output.lines
}

fn labelled_book(book: Book) -> String {
  "Book(id: "
  <> string.inspect(book.id)
  <> ", title: "
  <> string.inspect(book.title)
  <> ", author: "
  <> string.inspect(book.author)
  <> ", year: "
  <> string.inspect(book.year)
  <> ", in_stock: "
  <> string.inspect(book.in_stock)
  <> ")"
}
