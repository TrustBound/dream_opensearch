//// Tests for the code blocks in this module's README.md. The quick start
//// is also "The short version" of the getting started guide.
////
//// The quick start writes to the index `users`, by name. This is the only
//// test that uses that index on the real cluster of `opensearch_cluster`,
//// and it deletes the index at the end.

import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import fixtures/opensearch_cluster
import fixtures/readme_snippets_fixture.{quick_start}
import gleam/result
import snippets/readme_quick_start

pub fn tests() -> TestSuite {
  describe("README snippets", [
    group("Quick Start", [
      it("create client uses localhost 9200", fn() {
        // Act
        let opensearch = readme_quick_start.create_client()

        // Assert
        opensearch
        |> result.map(opensearch_cluster.base_url_of)
        |> should
        |> be_equal(Ok("http://localhost:9200"))
        |> or_fail_with("quick start create client uses localhost 9200")
      }),
      it("indexes, finds and deletes Alice on a real cluster", fn() {
        // Act
        let outcome = quick_start()

        // Assert
        outcome
        |> should
        |> be_equal(Ok(#("created", ["123"], "deleted")))
        |> or_fail_with("Alice should be created, found by name and deleted")
      }),
    ]),
  ])
}
