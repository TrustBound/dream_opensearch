//// Tests for the dream_opensearch snippet of the architecture reference,
//// against the real OpenSearch of `opensearch_cluster`. Each test uses its
//// own index and deletes it.

import dream_opensearch/client.{send_request}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import fixtures/opensearch_cluster.{as_text, base_url_of, with_index}
import gleam/dynamic/decode.{at}
import gleam/http.{Get}
import gleam/json.{parse}
import gleam/result.{map, replace_error, try}
import gleam/string.{replace}
import snippets/architecture_opensearch.{create_client, index_log_entry}

pub fn tests() -> TestSuite {
  describe("architecture snippet", [
    it("create client uses localhost 9200", fn() {
      // Arrange
      let opensearch = create_client()

      // Act
      let base_url = map(opensearch, base_url_of)

      // Assert
      base_url
      |> should
      |> be_equal(Ok("http://localhost:9200"))
      |> or_fail_with("create client uses localhost 9200")
    }),
    it("index log entry stores the message under doc-id-123", fn() {
      // Act
      let stored = {
        use opensearch, index <- with_index("logs")
        use _ <- try(
          index_log_entry(opensearch, index, "Started")
          |> as_text,
        )
        use body <- try(
          send_request(opensearch, Get, "/" <> index <> "/_doc/doc-id-123", "")
          |> as_text,
        )
        parse(body, at(["_source", "message"], decode.string))
        |> replace_error("Unexpected document: " <> body)
      }

      // Assert
      stored
      |> should
      |> be_equal(Ok("Started"))
      |> or_fail_with("The message should be stored")
    }),
    it("index log entry returns the created response body", fn() {
      // Act
      let answered = {
        use opensearch, index <- with_index("logs")
        // The index name varies, so put the name of the example in its place
        index_log_entry(opensearch, index, "Started")
        |> map(replace(_, index, "logs"))
        |> as_text
      }

      // Assert
      answered
      |> should
      |> be_equal(Ok(
        "{\"_index\":\"logs\",\"_id\":\"doc-id-123\",\"_version\":1,\"result\":\"created\",\"_shards\":{\"total\":2,\"successful\":1,\"failed\":0},\"_seq_no\":0,\"_primary_term\":1}",
      ))
      |> or_fail_with("index log entry returns the response body")
    }),
  ])
}
