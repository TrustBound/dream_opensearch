//// Tests for the snippets and the error table of the error handling guide
//// (docs/guides/handling-errors.md). The answers of OpenSearch come from
//// the real cluster of `opensearch_cluster`. The local test server of
//// `opensearch_test_server` stands in only for what a cluster cannot be
//// made to do on demand: close a connection with no answer, hold a request
//// with no answer, send a body that is not UTF-8. Refused connections go to
//// a port where nothing listens.
////
//// Each `text` block of the guide is a file in `test/outputs/`, and a test
//// here compares it with the real output (see `guide_output`).

import dream_errors.{Failed}
import dream_opensearch/client.{
  InvalidResponseBody, InvalidUrl, NoRecording, Rejected, TimedOut, Unavailable,
  format_error, new, run_request,
}
import dream_opensearch/document.{create_index, search}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import fixtures/guide_handling_errors_fixture.{
  client_for, labelled, load_missing_index_flag, search_books,
}
import fixtures/guide_output.{file, lines, stable_file, stable_json}
import fixtures/guide_responses.{bad_gateway_page, cluster_not_ready}
import fixtures/opensearch_cluster.{
  rejected_body, secured_base_url, with_index, with_two_indexes,
}
import fixtures/opensearch_test_server.{
  CloseWithoutAnswer, HoldWithoutAnswer, RespondBytes, await_request, base_url,
  port, request_line, start, start_sequence, unreachable_base_url,
}
import gleam/http.{Head}
import gleam/list
import gleam/result.{map_error, try}
import gleam/string.{inspect, replace}
import snippets/guide_handling_errors_classify.{error_details, worth_a_retry}
import snippets/guide_handling_errors_log.{failure_line}
import snippets/guide_handling_errors_not_found.{is_missing_index}
import snippets/guide_handling_errors_timeout.{client_with_timeout}

pub fn tests() -> TestSuite {
  describe("handling errors guide", [
    group("step 1: the errors", [
      it("a refused connection", fn() {
        // Act
        let searched =
          search_books(opensearch_cluster.client_for("http://127.0.0.1:1"))

        // Assert
        searched
        |> should
        |> be_equal(Error(Unavailable("Connection failed: Connection refused")))
        |> or_fail_with("Expected a refused connection")
      }),
      it("a host that does not resolve", fn() {
        // Act
        let searched =
          search_books(opensearch_cluster.client_for(
            "http://no-such-host.invalid:9200",
          ))

        // Assert
        searched
        |> should
        |> be_equal(
          Error(Unavailable(
            "Connection failed: DNS resolution failed (NXDOMAIN)",
          )),
        )
        |> or_fail_with("Expected a failed lookup")
      }),
      it("a server that closes the connection with no answer", fn() {
        // Arrange
        let server =
          start_sequence([
            CloseWithoutAnswer,
            CloseWithoutAnswer,
          ])
        let opensearch = opensearch_cluster.client_for(base_url(server))

        // Act
        let searched = search_books(opensearch)

        // Assert
        searched
        |> should
        |> be_equal(Error(Unavailable("Remote closed connection")))
        |> or_fail_with("Expected a closed connection")
      }),
      it("a closed connection makes the client send a POST one time", fn() {
        // Arrange
        let server =
          start_sequence([
            CloseWithoutAnswer,
            CloseWithoutAnswer,
          ])
        let opensearch = opensearch_cluster.client_for(base_url(server))

        // Act
        let searched = search_books(opensearch)

        // Assert
        [server, server]
        |> list.map(await_request)
        |> list.map(result.map(_, request_line))
        |> fn(requests) { #(searched, requests) }
        |> should
        |> be_equal(
          #(Error(Unavailable("Remote closed connection")), [
            Ok(#("POST", "/books/_search")),
            Error(Nil),
          ]),
        )
        |> or_fail_with("The POST should arrive one time only")
      }),
      it("a closed connection makes the client send a PUT two times", fn() {
        // Arrange
        let server =
          start_sequence([
            CloseWithoutAnswer,
            CloseWithoutAnswer,
          ])
        let opensearch = opensearch_cluster.client_for(base_url(server))

        // Act
        let indexed = document.index("books", "1", "{}", opensearch)

        // Assert
        [server, server]
        |> list.map(await_request)
        |> list.map(result.map(_, request_line))
        |> fn(requests) { #(indexed, requests) }
        |> should
        |> be_equal(
          #(Error(Unavailable("Remote closed connection")), [
            Ok(#("PUT", "/books/_doc/1")),
            Ok(#("PUT", "/books/_doc/1")),
          ]),
        )
        |> or_fail_with("The same PUT should arrive two times")
      }),
      it("a server that sends no answer within the timeout", fn() {
        // Arrange
        let server = start(HoldWithoutAnswer)
        let opensearch = client_with_timeout("127.0.0.1", port(server), 100)

        // Act
        let searched = search_books(opensearch)

        // Assert
        searched
        |> should
        |> be_equal(Error(TimedOut(timeout_ms: 100)))
        |> or_fail_with("Expected the timeout of the base request")
      }),
      it("a URL with no scheme", fn() {
        // Act
        let created = new("localhost:9200")

        // Assert
        created
        |> should
        |> be_equal(Error(InvalidUrl("the URL scheme must be http or https")))
        |> or_fail_with("Expected no scheme")
      }),
      it("a URL that cannot be parsed", fn() {
        // Act
        let created = new("http://[::1")

        // Assert
        created
        |> should
        |> be_equal(Error(InvalidUrl("the URL cannot be parsed")))
        |> or_fail_with("Expected a parse error")
      }),
      it("a password with a bare percent sign", fn() {
        // Act
        let created = new("http://admin:p%zz@localhost:9200")

        // Assert
        created
        |> should
        |> be_equal(
          Error(InvalidUrl(
            "the user name or password has invalid percent-encoding",
          )),
        )
        |> or_fail_with("Expected a credentials error")
      }),
      it("an OpenSearch error comes back as its status and body", fn() {
        // Act
        let searched = {
          use opensearch, index <- with_index("books")
          get_search_failure(index, opensearch)
        }

        // Assert
        searched
        |> should
        |> be_equal(stable_file("guide_handling_errors_missing_index", []))
        |> or_fail_with("Expected the error body")
      }),
      it("a plain text 401 comes back as its body", fn() {
        // Act
        let searched =
          search_books(opensearch_cluster.client_for(secured_base_url()))

        // Assert
        searched
        |> should
        |> be_equal(Error(Rejected(status: 401, body: "Unauthorized")))
        |> or_fail_with("Expected Unauthorized")
      }),
      it("an error status with no body has an empty body", fn() {
        // Act
        let checked = {
          use opensearch, index <- with_index("books")
          Ok(run_request(Head, "/" <> index, "", opensearch))
        }

        // Assert
        checked
        |> should
        |> be_equal(Ok(Error(Rejected(status: 404, body: ""))))
        |> or_fail_with("A HEAD for a missing index gets a 404 with no body")
      }),
      it("a body that is not UTF-8", fn() {
        // Act
        let searched = search_books(client_for(RespondBytes(200, <<255, 254>>)))

        // Assert
        searched
        |> should
        |> be_equal(Error(InvalidResponseBody(status: 200)))
        |> or_fail_with("Expected the UTF-8 error")
      }),
    ]),
    group("step 2: telling a missing index from a missing document", [
      it("tells a missing index from a missing document", fn() {
        // Act
        let found = {
          use opensearch, existing, missing <- with_two_indexes("users")
          use _ <- try(
            create_index(existing, "{}", opensearch)
            |> map_error(inspect),
          )

          use document_missing <- try(load_missing_index_flag(
            existing,
            opensearch,
          ))
          use index_missing <- try(load_missing_index_flag(missing, opensearch))
          Ok([document_missing, index_missing])
        }

        // Assert
        found
        |> should
        |> be_equal(Ok([False, True]))
        |> or_fail_with("Expected only the missing index to be named")
      }),
      it("names no missing index for an error of another kind", fn() {
        // Arrange
        let error =
          Failed(
            "OpenSearch rejected the request with status 400",
            Rejected(
              status: 400,
              body: "{\"error\":{\"type\":\"index_not_found_exception\",\"reason\":\"no such index [books]\"}}",
            ),
          )

        // Act
        let found = is_missing_index(error)

        // Assert
        found
        |> should
        |> be_equal(False)
        |> or_fail_with("Expected no missing index for a failure")
      }),
    ]),
    group("step 2: error_details", [
      it("error_details reads the type and the reason", fn() {
        // Act
        let details = {
          use opensearch, index <- with_index("books")
          search(index, "{}", opensearch)
          // The index name varies, so put the name of the guide in its place
          |> rejected_body
          |> map_error(replace(_, index, "books"))
          |> map_error(Rejected(status: 404, body: _))
          |> map_error(error_details)
          |> Ok
        }

        // Assert
        details
        |> result.map(map_error(_, labelled))
        |> should
        |> be_equal(Ok(Error(file("guide_handling_errors_classified"))))
        |> or_fail_with("Expected a 404 index_not_found_exception")
      }),
      it("error_details has no details for the other errors", fn() {
        // Arrange
        let errors = [
          Rejected(status: 401, body: "Unauthorized"),
          Rejected(status: 502, body: bad_gateway_page),
          Rejected(status: 404, body: ""),
          Unavailable("Connection failed: Connection refused"),
          TimedOut(timeout_ms: 30_000),
        ]

        // Act
        let details = list.map(errors, error_details)

        // Assert
        details
        |> should
        |> be_equal([Error(Nil), Error(Nil), Error(Nil), Error(Nil), Error(Nil)])
        |> or_fail_with("Only an OpenSearch error object has details")
      }),
    ]),
    group("step 3: retry", [
      it("worth_a_retry says yes to the passing failures", fn() {
        // Arrange
        let errors = [
          Unavailable("Connection failed: Connection refused"),
          Unavailable("Remote closed connection"),
          TimedOut(timeout_ms: 30_000),
          Rejected(status: 503, body: cluster_not_ready),
          Rejected(status: 429, body: ""),
          Rejected(status: 502, body: bad_gateway_page),
          Rejected(status: 504, body: ""),
        ]

        // Act
        let answers = list.map(errors, worth_a_retry)

        // Assert
        answers
        |> should
        |> be_equal([True, True, True, True, True, True, True])
        |> or_fail_with("All of these can pass")
      }),
      it("worth_a_retry says no to the rest", fn() {
        // Arrange
        let errors = [
          Rejected(status: 404, body: ""),
          Rejected(status: 400, body: ""),
          Rejected(status: 401, body: "Unauthorized"),
          InvalidUrl("the URL has no host"),
          InvalidResponseBody(status: 200),
          NoRecording(method: "GET", url: "http://localhost:9201/", details: ""),
        ]

        // Act
        let answers = list.map(errors, worth_a_retry)

        // Assert
        answers
        |> should
        |> be_equal([False, False, False, False, False, False])
        |> or_fail_with("None of these change on their own")
      }),
    ]),
    group("step 4: logs", [
      it("failure_line leaves out the user name and password", fn() {
        // Arrange
        let opensearch =
          opensearch_cluster.client_for(
            "https://admin:s3cret@search.example.com:9200",
          )

        let refused =
          search(
            "books",
            "{}",
            opensearch_cluster.client_for(unreachable_base_url()),
          )

        // Act
        let line =
          refused
          |> map_error(failure_line(_, opensearch))
          |> map_error(lines)

        // Assert
        line
        |> should
        |> be_equal(Error(file("guide_handling_errors_failure_line")))
        |> or_fail_with("The log line should not hold the password")
      }),
      it("address leaves out a port that the base URL does not set", fn() {
        // Act
        let address =
          guide_handling_errors_log.address(opensearch_cluster.client_for(
            "http://search.example.com",
          ))

        // Assert
        address
        |> should
        |> be_equal("http://search.example.com")
        |> or_fail_with("Expected no port")
      }),
    ]),
  ])
}

fn get_search_failure(index, opensearch) {
  case search(index, "{}", opensearch) {
    Ok(body) -> Error("Expected a 404, got: " <> body)
    // The index name varies, so put the name of the guide in its place
    Error(Rejected(status: 404, body:)) ->
      stable_json(replace(body, index, "books"), [])
    Error(error) -> Error(format_error(error))
  }
}
