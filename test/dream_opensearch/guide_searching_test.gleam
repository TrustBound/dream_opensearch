//// Tests for the snippets of the searching guide
//// (docs/guides/searching.md), against the real OpenSearch of
//// `opensearch_cluster`. Each test creates its own index with the mapping
//// of the managing indexes guide, loads three books, and deletes the index.
////
//// Each `text` block of the guide is a file in `test/outputs/`, and a test
//// here compares it with the real output (see `guide_output`). The
//// requests are checked on the local test server of
//// `opensearch_test_server`, because a cluster does not report the
//// requests it got.

import dream_opensearch/document.{search}
import dream_opensearch/query.{match, term}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import fixtures/guide_output.{file, lines, stable_body, stable_file, stable_json}
import fixtures/guide_searching_fixture.{
  gleam_for_erlang, labelled, learning_erlang, programming_gleam, sent_request,
  varying_fields, with_books,
}
import fixtures/opensearch_cluster.{as_text, described_body, refresh, with_index}
import gleam/result.{flatten, map, map_error, try}
import gleam/string.{starts_with}
import snippets/guide_searching_books.{
  SearchResult, books_about, books_by, books_published_between, search_books,
}
import snippets/guide_searching_bool.{in_stock_query}

pub fn tests() -> TestSuite {
  describe("searching guide", [
    group("step 1: match", [
      it("books_about finds the two Gleam books, best match first", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            books_about(index, "gleam", opensearch)
          })

        // Assert
        found
        |> map(labelled)
        |> should
        |> be_equal(Ok(file("guide_searching_books_about")))
        |> or_fail_with("gleam should match both Gleam titles")
      }),
      it("books_about sends a match query on the title", fn() {
        // Act
        let sent = sent_request(books_about("books", "gleam", _))

        // Assert
        sent
        |> should
        |> be_equal(Ok(file("guide_searching_match_request")))
        |> or_fail_with("Expected the request that the guide shows")
      }),
      it("OpenSearch answers the match query with both Gleam books", fn() {
        // Act
        let answer =
          with_books(fn(opensearch, index) {
            use body <- try(
              search(index, match("title", "gleam"), opensearch)
              |> as_text,
            )
            stable_body(body, index, "books", varying_fields)
          })
          |> flatten

        // Assert
        answer
        |> should
        |> be_equal(stable_file(
          "guide_searching_match_response",
          varying_fields,
        ))
        |> or_fail_with("Expected the body that the guide shows")
      }),
      it("books_about with no match is an empty result", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            books_about(index, "rust", opensearch)
          })

        // Assert
        found
        |> should
        |> be_equal(Ok(Ok(SearchResult(total: 0, books: []))))
        |> or_fail_with("No match is not an error")
      }),
    ]),
    group("step 2: term", [
      it("books_by sends a term query on the author", fn() {
        // Act
        let sent = sent_request(books_by("books", "Jo Lee", _))

        // Assert
        sent
        |> should
        |> be_equal(Ok(file("guide_searching_term_request")))
        |> or_fail_with("Expected the request that the guide shows")
      }),
      it("books_by finds the books of one author", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            books_by(index, "Jo Lee", opensearch)
          })

        // Assert
        found
        |> should
        |> be_equal(
          Ok(
            Ok(
              SearchResult(total: 2, books: [programming_gleam, learning_erlang]),
            ),
          ),
        )
        |> or_fail_with("Jo Lee wrote books 1 and 3")
      }),
      it("books_by needs the exact case of the keyword", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            books_by(index, "jo lee", opensearch)
          })

        // Assert
        found
        |> should
        |> be_equal(Ok(Ok(SearchResult(total: 0, books: []))))
        |> or_fail_with("A keyword is not analyzed")
      }),
      it("a term query on a text field finds nothing", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            search_books(index, term("title", "Programming Gleam"), opensearch)
          })

        // Assert
        found
        |> should
        |> be_equal(Ok(Ok(SearchResult(total: 0, books: []))))
        |> or_fail_with("A text field holds lower-case words")
      }),
      it("a term query sends a boolean as a string that works", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            search_books(index, term("in_stock", "false"), opensearch)
          })

        // Assert
        found
        |> should
        |> be_equal(Ok(Ok(SearchResult(total: 1, books: [gleam_for_erlang]))))
        |> or_fail_with("OpenSearch converts the string false")
      }),
    ]),
    group("step 3: range", [
      it("books_published_between sends a range query on the year", fn() {
        // Act
        let sent = sent_request(books_published_between("books", 2020, 2024, _))

        // Assert
        sent
        |> should
        |> be_equal(Ok(file("guide_searching_range_request")))
        |> or_fail_with("Expected the request that the guide shows")
      }),
      it("books_published_between includes both bounds", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            books_published_between(index, 2022, 2024, opensearch)
          })

        // Assert
        found
        |> should
        |> be_equal(
          Ok(
            Ok(
              SearchResult(total: 2, books: [
                programming_gleam,
                gleam_for_erlang,
              ]),
            ),
          ),
        )
        |> or_fail_with("2022 and 2024 are both in the range")
      }),
    ]),
    group("step 4: bool, paging and sorting", [
      it("in_stock_query builds the first page", fn() {
        // Act
        let query_json = in_stock_query("gleam", 2020, 1, 10)

        // Assert
        lines(query_json)
        |> should
        |> be_equal(file("guide_searching_in_stock_query"))
        |> or_fail_with("Expected the bool query of the guide")
      }),
      it("in_stock_query finds the Gleam book in stock from 2020 on", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            search_books(
              index,
              in_stock_query("gleam", 2020, 1, 10),
              opensearch,
            )
          })

        // Assert
        found
        |> should
        |> be_equal(Ok(Ok(SearchResult(total: 1, books: [programming_gleam]))))
        |> or_fail_with("Book 2 is not in stock, book 3 is not about Gleam")
      }),
      it("sorts all books in stock newest first, one to a page", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            search_books(
              index,
              "{\"query\":{\"term\":{\"in_stock\":true}},\"from\":1,\"size\":1,"
                <> "\"sort\":[{\"year\":{\"order\":\"desc\"}}]}",
              opensearch,
            )
          })

        // Assert
        found
        |> should
        |> be_equal(Ok(Ok(SearchResult(total: 2, books: [learning_erlang]))))
        |> or_fail_with("Page 2 of 1 holds the older book in stock")
      }),
    ]),
    group("failures", [
      it("a missing index comes back as its 404 body", fn() {
        // Act
        let found = {
          use opensearch, index <- with_index("books")
          get_missing_index(index, opensearch)
        }

        // Assert
        found
        |> should
        |> be_equal(stable_file("guide_searching_missing_index", varying_fields))
        |> or_fail_with("Expected the index_not_found_exception body")
      }),
      it("a query OpenSearch cannot parse comes back as its 400 body", fn() {
        // Act
        let found =
          with_books(fn(opensearch, index) {
            search_books(
              index,
              "{\"query\":{\"matches\":{\"title\":\"gleam\"}}}",
              opensearch,
            )
          })
          |> map(fn(searched) {
            case searched {
              Ok(_) -> Error("Expected a 400 for a misspelled query")
              Error(text) -> stable_json(described_body(text), varying_fields)
            }
          })
          |> flatten

        // Assert
        found
        |> should
        |> be_equal(stable_file("guide_searching_parse_error", varying_fields))
        |> or_fail_with("Expected the parsing_exception body")
      }),
      it("a hit without a year is an unexpected response", fn() {
        // Act
        let found = {
          use opensearch, index <- with_index("books")
          let notes =
            "{\"title\":\"Notes\",\"author\":\"Kim\",\"in_stock\":true}"
          use _ <- try(
            document.index(index, "9", notes, opensearch)
            |> as_text,
          )
          use Nil <- try(refresh(index, opensearch))
          books_about(index, "notes", opensearch)
          |> map_error(starts_with(_, "Unexpected search response: {\"took\":"))
          |> Ok
        }

        // Assert
        found
        |> should
        |> be_equal(Ok(Error(True)))
        |> or_fail_with("A book with no year should not decode")
      }),
    ]),
  ])
}

fn get_missing_index(index, opensearch) {
  case books_about(index, "gleam", opensearch) {
    Ok(_) -> Error("Expected a 404 for a missing index")
    Error(text) ->
      stable_body(described_body(text), index, "books", varying_fields)
  }
}
