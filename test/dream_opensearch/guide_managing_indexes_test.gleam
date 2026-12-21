//// Tests for the snippets of the managing indexes guide
//// (docs/guides/managing-indexes.md), against the real OpenSearch of
//// `opensearch_cluster`. Each test uses its own indexes and deletes them.
////
//// A real cluster always sends `count` and `created`, so the two tests of
//// a body with neither use the local test server of
//// `opensearch_test_server`, with a real refresh response as the body.
////
//// Each `text` block of the guide is a file in `test/outputs/`, and a test
//// here compares it with the real output (see `guide_output`). The request
//// of `copy_index` is checked on the local test server too, because a
//// cluster does not report the requests it got.

import dream_opensearch/client.{Rejected, Unavailable, format_error, run_request}
import dream_opensearch/document.{create_index, delete_index, search}
import dream_opensearch/query.{term}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import fixtures/guide_managing_indexes_fixture.{
  client_for_body, create_and_load, hit_total, load_two_books, stable_body,
  stable_file, varying_fields,
}
import fixtures/guide_output.{file, lines, stable_json}
import fixtures/guide_responses.{refreshed}
import fixtures/opensearch_cluster.{
  as_text, client_for, described_type_and_status, error_type_and_status,
  index_name, rejected_body, secured_admin_client, secured_client, with_index,
  with_index_on, with_two_indexes,
}
import fixtures/opensearch_test_server.{Respond, await_request, base_url, start}
import gleam/http.{Delete, Head, Post, Put}
import gleam/result.{map, map_error, try}
import snippets/guide_managing_indexes_create.{
  books_index_body, create_books_index, ensure_books_index,
}
import snippets/guide_managing_indexes_maintain.{
  copy_index, count_documents, delete_index_if_present, refresh_index,
}

pub fn tests() -> TestSuite {
  describe("managing indexes guide", [
    group("step 1: create", [
      it("books_index_body holds the settings and the mapping", fn() {
        // Act
        let body = books_index_body()

        // Assert
        lines(body)
        |> should
        |> be_equal(file("guide_managing_indexes_books_index_body"))
        |> or_fail_with("Expected the body of the guide")
      }),
      it("create_index answers acknowledged on a single node", fn() {
        // Act
        let created = {
          use opensearch, index <- with_index("books")
          use body <- try(
            create_index(index, books_index_body(), opensearch)
            |> as_text,
          )
          stable_body(body, index)
        }

        // Assert
        created
        |> should
        |> be_equal(stable_file("guide_managing_indexes_created"))
        |> or_fail_with("The primary shard starts, the replica waits")
      }),
      it("create_books_index returns an existing index as an error", fn() {
        // Act
        let created = {
          use opensearch, index <- with_index("books")
          use Nil <- try(
            create_books_index(index, opensearch)
            |> as_text,
          )
          get_create_failure(index, opensearch)
        }

        // Assert
        created
        |> should
        |> be_equal(stable_file("guide_managing_indexes_already_exists"))
        |> or_fail_with("The second create should fail")
      }),
      it("a strict mapping refuses a field it does not name", fn() {
        // Act
        let indexed = {
          use opensearch, index <- with_index("books")
          use Nil <- try(
            create_books_index(index, opensearch)
            |> as_text,
          )
          document.index(
            index,
            "1",
            "{\"title\":\"Programming Gleam\",\"auhtor\":\"Jo Lee\"}",
            opensearch,
          )
          |> map_error(error_type_and_status)
          |> Ok
        }

        // Assert
        indexed
        |> should
        |> be_equal(Ok(Error(Ok(#("strict_dynamic_mapping_exception", 400)))))
        |> or_fail_with("The typo auhtor should be refused")
      }),
    ]),
    group("step 2: create when missing", [
      it("ensure_books_index creates, then accepts the existing index", fn() {
        // Act
        let ensured = {
          use opensearch, index <- with_index("books")
          let first = ensure_books_index(index, opensearch)
          let second = ensure_books_index(index, opensearch)
          Ok(#(first, second))
        }

        // Assert
        ensured
        |> should
        |> be_equal(Ok(#(Ok(Nil), Ok(Nil))))
        |> or_fail_with("Both calls should be Ok")
      }),
      it("ensure_books_index keeps the error of an upper-case name", fn() {
        // Act
        let ensured = ensure_books_index("Books", opensearch_cluster.client())

        // Assert
        ensured
        |> rejected_body
        |> map_error(lines)
        |> should
        |> be_equal(Error(file("guide_managing_indexes_invalid_name")))
        |> or_fail_with("A bad name must not pass as already exists")
      }),
    ]),
    group("step 3: check, refresh and count", [
      it("index_exists is true for an index that exists", fn() {
        // Act
        let exists = {
          use opensearch, index <- with_index("books")
          use Nil <- try(
            create_books_index(index, opensearch)
            |> as_text,
          )
          guide_managing_indexes_maintain.index_exists(index, opensearch)
          |> as_text
        }

        // Assert
        exists
        |> should
        |> be_equal(Ok(True))
        |> or_fail_with("The index was just created")
      }),
      it("index_exists is false for a missing index", fn() {
        // Act
        let exists = {
          use opensearch, index <- with_index("books")
          guide_managing_indexes_maintain.index_exists(index, opensearch)
          |> as_text
        }

        // Assert
        exists
        |> should
        |> be_equal(Ok(False))
        |> or_fail_with("No index was created")
      }),
      it("index_exists keeps a 401 as an error", fn() {
        // Arrange
        let assert Ok(opensearch) = secured_client("admin", "not-the-password")

        // Act
        let exists =
          guide_managing_indexes_maintain.index_exists("books", opensearch)

        // Assert
        exists
        |> should
        |> be_equal(Error(Rejected(status: 401, body: "Unauthorized")))
        |> or_fail_with("A wrong password is not a missing index")
      }),
      it("a HEAD with a wrong password gets an empty error", fn() {
        // Arrange
        let assert Ok(opensearch) = secured_client("admin", "not-the-password")

        // Act
        let checked = run_request(Head, "/books", "", opensearch)

        // Assert
        checked
        |> should
        |> be_equal(Error(Rejected(status: 401, body: "")))
        |> or_fail_with("A HEAD answer has no body, a 401 neither")
      }),
      it("index_exists keeps a connection error", fn() {
        // Act
        let exists =
          guide_managing_indexes_maintain.index_exists(
            "books",
            client_for("http://127.0.0.1:1"),
          )

        // Assert
        exists
        |> should
        |> be_equal(Error(Unavailable("Connection failed: Connection refused")))
        |> or_fail_with("A refused connection is not a missing index")
      }),
      it("count_documents counts the documents after a refresh", fn() {
        // Act
        let counted = {
          use opensearch, index <- with_index("books")
          use Nil <- try(create_and_load(index, opensearch))
          count_documents(index, opensearch)
        }

        // Assert
        counted
        |> should
        |> be_equal(Ok(2))
        |> or_fail_with("Two books were loaded")
      }),
      it("count_documents names a body it cannot read", fn() {
        // Act
        let counted = count_documents("books", client_for_body(refreshed))

        // Assert
        counted
        |> should
        |> be_equal(Error("Unexpected count response: " <> refreshed))
        |> or_fail_with("A body with no count is unexpected")
      }),
    ]),
    group("step 4: copy", [
      it("copy_index copies every document", fn() {
        // Act
        let copied = {
          use opensearch, source, destination <- with_two_indexes("books")
          use Nil <- try(create_and_load(source, opensearch))
          use Nil <- try(
            create_books_index(destination, opensearch)
            |> as_text,
          )
          use created <- try(copy_index(source, destination, opensearch))
          use Nil <- try(
            refresh_index(destination, opensearch)
            |> as_text,
          )
          use counted <- try(count_documents(destination, opensearch))
          Ok(#(created, counted))
        }

        // Assert
        copied
        |> should
        |> be_equal(Ok(#(2, 2)))
        |> or_fail_with("Both books should be in the new index")
      }),
      it("copy_index sends the source and the destination to _reindex", fn() {
        // Arrange
        let server =
          start(Respond(200, file("guide_managing_indexes_reindex_response")))
        let opensearch = client_for(base_url(server))

        // Act
        let _copied = copy_index("books_v1", "books_v2", opensearch)
        let sent = {
          use request <- map(await_request(server))
          guide_output.request(request.method, request.target, request.body)
        }

        // Assert
        sent
        |> should
        |> be_equal(Ok(file("guide_managing_indexes_reindex_request")))
        |> or_fail_with("Expected the request that the guide shows")
      }),
      it("OpenSearch answers the reindex when it has copied both books", fn() {
        // Act
        let answer = {
          use opensearch, source, destination <- with_two_indexes("books")
          use Nil <- try(create_and_load(source, opensearch))
          use Nil <- try(
            create_books_index(destination, opensearch)
            |> as_text,
          )
          use body <- try(
            run_request(
              Post,
              "/_reindex",
              "{\"source\":{\"index\":\""
                <> source
                <> "\"},\"dest\":{\"index\":\""
                <> destination
                <> "\"}}",
              opensearch,
            )
            |> as_text,
          )
          stable_json(body, varying_fields)
        }

        // Assert
        answer
        |> should
        |> be_equal(stable_file("guide_managing_indexes_reindex_response"))
        |> or_fail_with("Expected the body that the guide shows")
      }),
      it("copy_index from a missing index is a 404", fn() {
        // Act
        let copied = {
          use opensearch, source, destination <- with_two_indexes("books")
          copy_index(source, destination, opensearch)
          |> map_error(described_type_and_status)
          |> Ok
        }

        // Assert
        copied
        |> should
        |> be_equal(Ok(Error(Ok(#("index_not_found_exception", 404)))))
        |> or_fail_with("The source does not exist")
      }),
      it("copy_index names a body it cannot read", fn() {
        // Act
        let copied =
          copy_index("books_v1", "books_v2", client_for_body(refreshed))

        // Assert
        copied
        |> should
        |> be_equal(Error("Unexpected reindex response: " <> refreshed))
        |> or_fail_with("A body with no created is unexpected")
      }),
      it("a mapping cannot change the type of a field", fn() {
        // Act
        let changed = {
          use opensearch, index <- with_index("books")
          use Nil <- try(
            create_books_index(index, opensearch)
            |> as_text,
          )
          run_request(
            Put,
            "/" <> index <> "/_mapping",
            "{\"properties\":{\"author\":{\"type\":\"text\"}}}",
            opensearch,
          )
          |> map_error(error_type_and_status)
          |> Ok
        }

        // Assert
        changed
        |> should
        |> be_equal(Ok(Error(Ok(#("illegal_argument_exception", 400)))))
        |> or_fail_with("keyword cannot become text")
      }),
      it("a first write without a mapping breaks term on author", fn() {
        // Act
        let total = {
          use opensearch, index <- with_index("books")
          use Nil <- try(load_two_books(index, opensearch))
          use Nil <- try(
            refresh_index(index, opensearch)
            |> as_text,
          )
          use body <- try(
            search(index, term("author", "Jo Lee"), opensearch)
            |> as_text,
          )
          hit_total(body)
        }

        // Assert
        total
        |> should
        |> be_equal(Ok(0))
        |> or_fail_with("The guessed type of author is text")
      }),
    ]),
    group("step 5: delete", [
      it("delete_index_if_present deletes, then accepts a missing index", fn() {
        // Act
        let deleted = {
          use opensearch, index <- with_index("books")
          use Nil <- try(
            create_books_index(index, opensearch)
            |> as_text,
          )
          let first = delete_index_if_present(index, opensearch)
          let second = delete_index_if_present(index, opensearch)
          use exists <- try(
            guide_managing_indexes_maintain.index_exists(index, opensearch)
            |> as_text,
          )
          Ok(#(first, second, exists))
        }

        // Assert
        deleted
        |> should
        |> be_equal(Ok(#(Ok(Nil), Ok(Nil), False)))
        |> or_fail_with("The index should be gone")
      }),
      it("delete_index_if_present keeps a 403 of a user without rights", fn() {
        // Act
        let deleted = {
          use admin <- try(secured_admin_client())
          use index <- with_index_on("books", admin)
          let user = index_name("reader")
          let user_path = "/_plugins/_security/api/internalusers/" <> user
          use _ <- try(
            run_request(
              Put,
              user_path,
              "{\"password\":\"Reader-Pa55word!\",\"backend_roles\":[]}",
              admin,
            )
            |> as_text,
          )
          use Nil <- try(
            create_books_index(index, admin)
            |> as_text,
          )
          use reader <- try(secured_client(user, "Reader-Pa55word!"))
          let outcome =
            delete_index_if_present(index, reader)
            |> map_error(error_type_and_status)
          use _ <- try(
            run_request(Delete, user_path, "", admin)
            |> as_text,
          )
          Ok(outcome)
        }

        // Assert
        deleted
        |> should
        |> be_equal(Ok(Error(Ok(#("security_exception", 403)))))
        |> or_fail_with("A user without rights gets 403, not 401")
      }),
      it("delete_index with * deletes every index that matches", fn() {
        // Act
        let left = {
          use opensearch, index <- with_index("wildcard")
          let copy = index <> "_copy"
          let outcome = {
            use Nil <- try(
              create_books_index(index, opensearch)
              |> as_text,
            )
            use Nil <- try(
              create_books_index(copy, opensearch)
              |> as_text,
            )
            use _ <- try(
              delete_index(index <> "*", opensearch)
              |> as_text,
            )
            use index_exists <- try(
              guide_managing_indexes_maintain.index_exists(index, opensearch)
              |> as_text,
            )
            use copy_exists <- try(
              guide_managing_indexes_maintain.index_exists(copy, opensearch)
              |> as_text,
            )
            Ok(#(index_exists, copy_exists))
          }
          use Nil <- try(
            delete_index_if_present(copy, opensearch)
            |> as_text,
          )
          outcome
        }

        // Assert
        left
        |> should
        |> be_equal(Ok(#(False, False)))
        |> or_fail_with("The encoded * is still a wildcard to OpenSearch")
      }),
    ]),
  ])
}

fn get_create_failure(index, opensearch) {
  case create_books_index(index, opensearch) {
    Ok(Nil) -> Error("Expected a 400 for an index that exists")
    Error(Rejected(body:, ..)) -> stable_body(body, index)
    Error(error) -> Error(format_error(error))
  }
}
