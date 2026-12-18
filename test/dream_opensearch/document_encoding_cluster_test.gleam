//// Proof against the real OpenSearch that the `document` functions keep
//// index names and document IDs whole: a document with a special ID is
//// stored under exactly that ID, found by it, and deleted, and the
//// document `a` next to it is not touched. An index name that OpenSearch
//// refuses comes back as the real error of OpenSearch.

import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import fixtures/document_encoding_cluster_fixture.{
  RoundTrip, create_refused_index, round_trip,
}

pub fn tests() -> TestSuite {
  describe("dream_opensearch/document: path encoding on a real cluster", [
    group("document IDs", [
      it("stores, finds and deletes the ID a#b", fn() {
        // Act
        let trip = round_trip("a#b")

        // Assert
        trip
        |> should
        |> be_equal(Ok(RoundTrip(["a#b"], "deleted", ["a"])))
        |> or_fail_with("a#b must not touch document a")
      }),
      it("stores, finds and deletes the ID a/b", fn() {
        // Act
        let trip = round_trip("a/b")

        // Assert
        trip
        |> should
        |> be_equal(Ok(RoundTrip(["a/b"], "deleted", ["a"])))
        |> or_fail_with("a/b must be one ID")
      }),
      it("stores, finds and deletes the ID a?b=1", fn() {
        // Act
        let trip = round_trip("a?b=1")

        // Assert
        trip
        |> should
        |> be_equal(Ok(RoundTrip(["a?b=1"], "deleted", ["a"])))
        |> or_fail_with("a?b=1 must not become a query string")
      }),
      it("stores, finds and deletes the ID my id", fn() {
        // Act
        let trip = round_trip("my id")

        // Assert
        trip
        |> should
        |> be_equal(Ok(RoundTrip(["my id"], "deleted", ["a"])))
        |> or_fail_with("my id must reach OpenSearch")
      }),
      it("stores, finds and deletes a non-ASCII ID", fn() {
        // Act
        let trip = round_trip("café ☕")

        // Assert
        trip
        |> should
        |> be_equal(Ok(RoundTrip(["café ☕"], "deleted", ["a"])))
        |> or_fail_with("The UTF-8 ID must come back the same")
      }),
      it("stores, finds and deletes an ID that looks encoded", fn() {
        // Act
        let trip = round_trip("a%20b")

        // Assert
        trip
        |> should
        |> be_equal(Ok(RoundTrip(["a%20b"], "deleted", ["a"])))
        |> or_fail_with("%20 in an ID must stay %20, not a space")
      }),
    ]),
    group("index names that OpenSearch refuses", [
      it("an upper-case name gets invalid_index_name_exception", fn() {
        // Act
        let refused = create_refused_index("Books")

        // Assert
        refused
        |> should
        |> be_equal(
          Ok(#(
            "invalid_index_name_exception",
            "Invalid index name [Books], must be lowercase",
          )),
        )
        |> or_fail_with("OpenSearch should refuse the upper case")
      }),
      it("a name with # gets invalid_index_name_exception", fn() {
        // Act
        let refused = create_refused_index("a#b")

        // Assert
        refused
        |> should
        |> be_equal(
          Ok(#(
            "invalid_index_name_exception",
            "Invalid index name [a#b], must not contain '#'",
          )),
        )
        |> or_fail_with("The whole name a#b should reach OpenSearch")
      }),
      it("a name with a space gets invalid_index_name_exception", fn() {
        // Act
        let refused = create_refused_index("my books")

        // Assert
        refused
        |> should
        |> be_equal(
          Ok(#(
            "invalid_index_name_exception",
            "Invalid index name [my books], must not contain the following characters [ , \", *, \\, <, |, ,, >, /, ?]",
          )),
        )
        |> or_fail_with("The whole name my books should reach OpenSearch")
      }),
    ]),
  ])
}
