//// Guide: Searching an index, steps 1 to 3
////
//// Searches an index of books with the query builders and reads the hits
//// into Gleam values.

import dream_opensearch/client.{type Client, describe_error}
import dream_opensearch/document.{search}
import dream_opensearch/query.{match, range, term}
import gleam/dynamic/decode.{
  type Decoder, bool, field, list, string, subfield, success,
}
import gleam/int.{to_string}
import gleam/json.{parse}
import gleam/result.{map_error, replace_error, try}

pub type Book {
  Book(id: String, title: String, author: String, year: Int, in_stock: Bool)
}

pub type SearchResult {
  /// `total` counts every match, `books` holds one page of them.
  SearchResult(total: Int, books: List(Book))
}

/// Sends `query_json` to `index` and reads the hits.
pub fn search_books(
  opensearch: Client,
  index: String,
  query_json: String,
) -> Result(SearchResult, String) {
  use body <- try(
    search(opensearch, index, query_json)
    |> map_error(describe_error),
  )
  search_result_from_response(body)
}

/// Reads the total and the books out of the body of a search response.
pub fn search_result_from_response(
  body: String,
) -> Result(SearchResult, String) {
  parse(body, search_result_decoder())
  |> replace_error("Unexpected search response: " <> body)
}

/// Full-text search in the titles.
pub fn books_about(
  opensearch: Client,
  index: String,
  words: String,
) -> Result(SearchResult, String) {
  search_books(opensearch, index, match("title", words))
}

/// The books of one author, spelled exactly as stored.
pub fn books_by(
  opensearch: Client,
  index: String,
  author: String,
) -> Result(SearchResult, String) {
  search_books(opensearch, index, term("author", author))
}

/// The books published from `first_year` to `last_year`, both included.
pub fn books_published_between(
  opensearch: Client,
  index: String,
  first_year: Int,
  last_year: Int,
) -> Result(SearchResult, String) {
  let years = range("year", to_string(first_year), to_string(last_year))
  search_books(opensearch, index, years)
}

fn search_result_decoder() -> Decoder(SearchResult) {
  use total <- subfield(["hits", "total", "value"], decode.int)
  use books <- subfield(["hits", "hits"], list(book_hit()))
  success(SearchResult(total:, books:))
}

fn book_hit() -> Decoder(Book) {
  use id <- field("_id", string)
  use title <- subfield(["_source", "title"], string)
  use author <- subfield(["_source", "author"], string)
  use year <- subfield(["_source", "year"], decode.int)
  use in_stock <- subfield(["_source", "in_stock"], bool)
  success(Book(id:, title:, author:, year:, in_stock:))
}
