//// Fixtures of the tests in `dream_opensearch/guide_getting_started_test.gleam`.

import dream_opensearch/client.{type Client}
import dream_opensearch/document
import fixtures/guide_output
import fixtures/opensearch_cluster
import fixtures/opensearch_test_server.{type TestServer}
import gleam/dynamic/decode
import gleam/http
import gleam/json
import gleam/list
import gleam/result
import gleam/string
import snippets/guide_getting_started_user_store.{type User, User}

pub const alice = User(id: "123", name: "Alice", email: "alice@example.com")

/// The fields of a response body that change from run to run.
pub const varying_fields = ["took", "max_score", "_score"]

pub fn base_url(opensearch: Client) -> String {
  opensearch_cluster.base_url_of(opensearch)
}

/// `result` and `_version` of the body of an index or delete response.
pub fn result_and_version(body: String) -> Result(#(String, Int), String) {
  let decoder = {
    use outcome <- decode.field("result", decode.string)
    use version <- decode.field("_version", decode.int)
    decode.success(#(outcome, version))
  }
  json.parse(body, decoder)
  |> result.replace_error("Unexpected body: " <> body)
}

/// The `type` of the field `field` in the mapping of `index`.
pub fn field_type(
  opensearch: Client,
  index: String,
  field: String,
) -> Result(String, String) {
  use body <- result.try(
    client.send_request(opensearch, http.Get, "/" <> index <> "/_mapping", "")
    |> opensearch_cluster.as_text,
  )
  json.parse(
    body,
    decode.at([index, "mappings", "properties", field, "type"], decode.string),
  )
  |> result.replace_error("Unexpected mapping: " <> body)
}

/// The next request that `server` got, as the guide shows a request.
pub fn captured_request(server: TestServer) -> Result(String, Nil) {
  use request <- result.map(opensearch_test_server.await_request(server))
  guide_output.request(request.method, request.target, request.body)
}

/// `found` with the field labels of `User`, as the guide shows it.
pub fn labelled_users(found: Result(List(User), String)) -> String {
  case found {
    Ok(users) ->
      "Ok([" <> string.join(list.map(users, labelled_user), ", ") <> "])"
    Error(message) -> "Error(" <> string.inspect(message) <> ")"
  }
  |> guide_output.lines
}

fn labelled_user(user: User) -> String {
  "User(id: "
  <> string.inspect(user.id)
  <> ", name: "
  <> string.inspect(user.name)
  <> ", email: "
  <> string.inspect(user.email)
  <> ")"
}

pub fn create_empty_index(
  opensearch: Client,
  index: String,
) -> Result(Nil, String) {
  document.create_index(opensearch, index, "{}")
  |> result.replace(Nil)
  |> opensearch_cluster.as_text
}
