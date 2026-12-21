//// Tests for the snippets of the getting started guide
//// (docs/guides/getting-started.md), against the real OpenSearch of
//// `opensearch_cluster`. Each test uses its own index and deletes it.
////
//// The requests that the guide shows (request lines, bodies and the
//// `authorization` header) are checked on the local test server of
//// `opensearch_test_server`, because a cluster does not report the
//// requests it got.
////
//// Each `text` block of the guide is a file in `test/outputs/`, and a test
//// here compares it with the real output (see `guide_output`).

import dream_opensearch/client.{Rejected, format_error}
import dream_opensearch/document.{delete, search}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import fixtures/guide_getting_started_fixture.{
  alice, base_url, captured_request, create_empty_index, field_type,
  labelled_users, result_and_version, varying_fields,
}
import fixtures/guide_output.{file, inspected, lines, stable_body, stable_file}
import fixtures/guide_responses.{alice_found, refreshed, user_indexed}
import fixtures/opensearch_cluster.{
  as_text, client_for, described_type_and_status, error_type_and_status,
  rejected_body, secured_admin_password, secured_base_url, with_index,
  with_index_on,
}
import fixtures/opensearch_test_server.{
  Respond, await_request, header_values, start, start_sequence,
}
import gleam/list
import gleam/result.{all, map_error, try}
import gleam/string.{concat}
import snippets/guide_getting_started_connect.{local_client, secured_client}
import snippets/guide_getting_started_user_store.{
  delete_user, find_users_by_name, refresh, save_and_find, save_user,
  users_from_response,
}

pub fn tests() -> TestSuite {
  describe("getting started guide", [
    group("step 1: connect", [
      it("local_client points to localhost 9200", fn() {
        // Act
        let opensearch = local_client()

        // Assert
        opensearch
        |> result.map(base_url)
        |> should
        |> be_equal(Ok("http://localhost:9200"))
        |> or_fail_with("local_client should use localhost:9200")
      }),
      it("secured_client sends the user name and password in Base64", fn() {
        // Arrange
        let server = start(Respond(201, "{}"))
        let assert Ok(opensearch) =
          secured_client(
            opensearch_test_server.base_url(server),
            "admin",
            "p@ss:w/rd",
          )

        // Act
        let _saved = save_user("users", alice, opensearch)
        let sent = {
          use request <- result.map(await_request(server))
          header_values(request, "authorization")
          |> list.map(fn(value) { lines("authorization: " <> value) })
          |> concat
        }

        // Assert
        sent
        |> should
        |> be_equal(Ok(file("guide_getting_started_authorization")))
        |> or_fail_with("Expected one Basic header for admin:p@ss:w/rd")
      }),
      it("secured_client saves a user on a secured cluster", fn() {
        // Arrange
        let assert Ok(opensearch) =
          secured_client(secured_base_url(), "admin", secured_admin_password)

        // Act
        let saved = {
          use index <- with_index_on("users", opensearch)
          Ok(save_user(index, alice, opensearch))
        }

        // Assert
        saved
        |> should
        |> be_equal(Ok(Ok(Nil)))
        |> or_fail_with("The password with : @ and / should be accepted")
      }),
      it("a wrong password gets Unauthorized from a secured cluster", fn() {
        // Arrange
        let assert Ok(opensearch) =
          secured_client(secured_base_url(), "admin", "not-the-password")

        // Act
        let saved = save_user("users", alice, opensearch)

        // Assert
        saved
        |> should
        |> be_equal(Error(Rejected(status: 401, body: "Unauthorized")))
        |> or_fail_with("A 401 should come back as its plain text body")
      }),
      it("no credentials get Unauthorized from a secured cluster", fn() {
        // Arrange
        let opensearch = client_for(secured_base_url())

        // Act
        let found = find_users_by_name("users", "alice", opensearch)

        // Assert
        found
        |> should
        |> be_equal(Error(
          "OpenSearch rejected the request with status 401: Unauthorized",
        ))
        |> or_fail_with("A request with no credentials gets a 401")
      }),
    ]),
    group("step 2: save a user", [
      it("save_user sends the user to PUT /<index>/_doc/<id>", fn() {
        // Arrange
        let server = start(Respond(201, user_indexed))
        let opensearch = client_for(opensearch_test_server.base_url(server))

        // Act
        let _saved = save_user("users", alice, opensearch)
        let sent = captured_request(server)

        // Assert
        sent
        |> should
        |> be_equal(Ok(file("guide_getting_started_save_request")))
        |> or_fail_with("Expected the request that the guide shows")
      }),
      it("OpenSearch answers the first save with result created", fn() {
        // Act
        let answer = {
          use opensearch, index <- with_index("users")
          use body <- try(
            document.index(
              index,
              "123",
              "{\"name\":\"Alice\",\"email\":\"alice@example.com\"}",
              opensearch,
            )
            |> as_text,
          )
          stable_body(body, index, "users", varying_fields)
        }

        // Assert
        answer
        |> should
        |> be_equal(stable_file(
          "guide_getting_started_save_response",
          varying_fields,
        ))
        |> or_fail_with("Expected the body that the guide shows")
      }),
      it("save_user creates the index on the first write", fn() {
        // Act
        let stored = {
          use opensearch, index <- with_index("users")
          use Nil <- try(
            save_user(index, alice, opensearch)
            |> as_text,
          )
          field_type(index, "name", opensearch)
        }

        // Assert
        stored
        |> should
        |> be_equal(Ok("text"))
        |> or_fail_with("OpenSearch should guess text for the name")
      }),
      it("indexing the same ID twice creates, then updates", fn() {
        // Act
        let outcomes = {
          use opensearch, index <- with_index("users")
          let body = "{\"name\":\"Alice\",\"email\":\"alice@example.com\"}"
          use first <- try(
            document.index(index, "123", body, opensearch)
            |> as_text,
          )
          use second <- try(
            document.index(index, "123", body, opensearch)
            |> as_text,
          )
          [first, second]
          |> list.map(result_and_version)
          |> all
        }

        // Assert
        outcomes
        |> should
        |> be_equal(Ok([#("created", 1), #("updated", 2)]))
        |> or_fail_with("The second save should replace the first")
      }),
    ]),
    group("step 3: find users", [
      it("a search right after the save finds nobody", fn() {
        // Act
        let found = {
          use opensearch, index <- with_index("users")
          use Nil <- try(
            save_user(index, alice, opensearch)
            |> as_text,
          )
          find_users_by_name(index, "alice", opensearch)
        }

        // Assert
        found
        |> should
        |> be_equal(Ok([]))
        |> or_fail_with("A new document is not visible before a refresh")
      }),
      it("find_users_by_name finds Alice after a refresh", fn() {
        // Act
        let found = {
          use opensearch, index <- with_index("users")
          use Nil <- try(
            save_user(index, alice, opensearch)
            |> as_text,
          )
          use Nil <- try(
            refresh(index, opensearch)
            |> as_text,
          )
          find_users_by_name(index, "alice", opensearch)
        }

        // Assert
        found
        |> labelled_users
        |> should
        |> be_equal(file("guide_getting_started_found_users"))
        |> or_fail_with("alice should match Alice")
      }),
      it("find_users_by_name sends a match query to the search endpoint", fn() {
        // Arrange
        let server = start(Respond(200, alice_found))
        let opensearch = client_for(opensearch_test_server.base_url(server))

        // Act
        let _found = find_users_by_name("users", "alice", opensearch)
        let sent = captured_request(server)

        // Assert
        sent
        |> should
        |> be_equal(Ok(file("guide_getting_started_search_request")))
        |> or_fail_with("Expected the request that the guide shows")
      }),
      it("OpenSearch answers the search with Alice under hits.hits", fn() {
        // Act
        let answer = {
          use opensearch, index <- with_index("users")
          use Nil <- try(
            save_user(index, alice, opensearch)
            |> as_text,
          )
          use Nil <- try(
            refresh(index, opensearch)
            |> as_text,
          )
          use body <- try(
            search(
              index,
              "{\"query\":{\"match\":{\"name\":\"alice\"}}}",
              opensearch,
            )
            |> as_text,
          )
          stable_body(body, index, "users", varying_fields)
        }

        // Assert
        answer
        |> should
        |> be_equal(stable_file(
          "guide_getting_started_search_response",
          varying_fields,
        ))
        |> or_fail_with("Expected the body that the guide shows")
      }),
      it("find_users_by_name returns the 404 of a missing index", fn() {
        // Act
        let found = {
          use opensearch, index <- with_index("users")
          find_users_by_name(index, "alice", opensearch)
          |> map_error(described_type_and_status)
          |> Ok
        }

        // Assert
        found
        |> should
        |> be_equal(Ok(Error(Ok(#("index_not_found_exception", 404)))))
        |> or_fail_with("A missing index should come back as its body")
      }),
      it("users_from_response names a body it cannot read", fn() {
        // Act
        let users = users_from_response("{}")

        // Assert
        users
        |> should
        |> be_equal(Error("Unexpected search response: {}"))
        |> or_fail_with("An empty object has no hits")
      }),
    ]),
    group("step 4: delete a user", [
      it("delete_user deletes the document of the user", fn() {
        // Act
        let left = {
          use opensearch, index <- with_index("users")
          use Nil <- try(
            save_user(index, alice, opensearch)
            |> as_text,
          )
          use Nil <- try(
            delete_user(index, "123", opensearch)
            |> as_text,
          )
          use Nil <- try(
            refresh(index, opensearch)
            |> as_text,
          )
          find_users_by_name(index, "alice", opensearch)
        }

        // Assert
        left
        |> should
        |> be_equal(Ok([]))
        |> or_fail_with("Alice should be gone")
      }),
      it("a delete of a missing document is a 404 with not_found", fn() {
        // Act
        let deleted = {
          use opensearch, index <- with_index("users")
          use Nil <- try(create_empty_index(index, opensearch))
          delete(index, "123", opensearch)
          |> rejected_body
          |> map_error(result_and_version)
          |> Ok
        }

        // Assert
        deleted
        |> should
        |> be_equal(Ok(Error(Ok(#("not_found", 1)))))
        |> or_fail_with("The 404 body has result not_found")
      }),
      it(
        "a delete after two saves and a delete is not_found at version 4",
        fn() {
          // Act
          let answer = {
            use opensearch, index <- with_index("users")
            use Nil <- try(
              save_user(index, alice, opensearch)
              |> as_text,
            )
            use Nil <- try(
              save_user(index, alice, opensearch)
              |> as_text,
            )
            use _deleted <- try(
              delete(index, "123", opensearch)
              |> as_text,
            )
            get_delete_failure(index, opensearch)
          }

          // Assert
          answer
          |> should
          |> be_equal(stable_file(
            "guide_getting_started_delete_not_found",
            varying_fields,
          ))
          |> or_fail_with("Expected the body that the guide shows")
        },
      ),
      it("delete_user accepts a user that is not there", fn() {
        // Act
        let deleted = {
          use opensearch, index <- with_index("users")
          use Nil <- try(create_empty_index(index, opensearch))
          Ok(delete_user(index, "123", opensearch))
        }

        // Assert
        deleted
        |> should
        |> be_equal(Ok(Ok(Nil)))
        |> or_fail_with("A not_found result should be Ok")
      }),
      it("delete_user returns a missing index as an error", fn() {
        // Act
        let deleted = {
          use opensearch, index <- with_index("users")
          delete_user(index, "123", opensearch)
          |> map_error(error_type_and_status)
          |> Ok
        }

        // Assert
        deleted
        |> should
        |> be_equal(Ok(Error(Ok(#("index_not_found_exception", 404)))))
        |> or_fail_with("A missing index should stay an error")
      }),
    ]),
    group("step 5: the program", [
      it("save_and_find returns Alice", fn() {
        // Act
        let found = {
          use opensearch, index <- with_index("users")
          Ok(save_and_find(index, opensearch))
        }

        // Assert
        found
        |> should
        |> be_equal(Ok(Ok([alice])))
        |> or_fail_with("save_and_find should find Alice")
      }),
      it("main prints the result of save_and_find like this", fn() {
        // Act
        let printed = {
          use opensearch, index <- with_index("users")
          save_and_find(index, opensearch)
          |> inspected
          |> Ok
        }

        // Assert
        printed
        |> should
        |> be_equal(Ok(file("guide_getting_started_main_output")))
        |> or_fail_with("string.inspect should leave out the labels")
      }),
      it("save_and_find saves, refreshes and searches, in that order", fn() {
        // Arrange
        let server =
          start_sequence([
            Respond(201, user_indexed),
            Respond(200, refreshed),
            Respond(200, alice_found),
          ])
        let opensearch = client_for(opensearch_test_server.base_url(server))

        // Act
        let found = save_and_find("users", opensearch)

        // Assert
        [server, server, server]
        |> list.map(await_request)
        |> all
        |> result.map(
          list.map(_, fn(request) {
            guide_output.request(request.method, request.target, "")
          }),
        )
        |> result.map(fn(requests) { #(found, concat(requests)) })
        |> should
        |> be_equal(
          Ok(#(
            Ok([alice]),
            file("guide_getting_started_save_and_find_requests"),
          )),
        )
        |> or_fail_with("Expected save, refresh, search")
      }),
    ]),
  ])
}

fn get_delete_failure(index, opensearch) {
  case delete(index, "123", opensearch) {
    Ok(body) -> Error("Expected a 404, got: " <> body)
    Error(Rejected(body:, ..)) ->
      stable_body(body, index, "users", varying_fields)
    Error(error) -> Error(format_error(error))
  }
}
