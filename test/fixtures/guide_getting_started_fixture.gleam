//// Fixtures of the tests in `dream_opensearch/guide_getting_started_test.gleam`.

import dream_opensearch/client.{type Client, send_request}
import dream_opensearch/document.{create_index}
import fixtures/guide_output.{lines}
import fixtures/opensearch_cluster.{as_text, base_url_of}
import fixtures/opensearch_test_server.{type TestServer, await_request}
import gleam/dynamic/decode.{at, int, success}
import gleam/http.{Get}
import gleam/json.{parse}
import gleam/list
import gleam/result.{replace, replace_error, try}
import gleam/string.{inspect, join}
import snippets/guide_getting_started_user_store.{type User, User}

pub const alice = User(id: "123", name: "Alice", email: "alice@example.com")

/// The fields of a response body that change from run to run.
pub const varying_fields = ["took", "max_score", "_score"]

pub fn base_url(opensearch: Client) -> String {
  base_url_of(opensearch)
}

/// `result` and `_version` of the body of an index or delete response.
pub fn result_and_version(body: String) -> Result(#(String, Int), String) {
  let decoder = {
    use outcome <- decode.field("result", decode.string)
    use version <- decode.field("_version", int)
    success(#(outcome, version))
  }
  parse(body, decoder)
  |> replace_error("Unexpected body: " <> body)
}

/// The `type` of the field `field` in the mapping of `index`.
pub fn field_type(
  opensearch: Client,
  index: String,
  field: String,
) -> Result(String, String) {
  use body <- try(
    send_request(opensearch, Get, "/" <> index <> "/_mapping", "")
    |> as_text,
  )
  parse(
    body,
    at([index, "mappings", "properties", field, "type"], decode.string),
  )
  |> replace_error("Unexpected mapping: " <> body)
}

/// The next request that `server` got, as the guide shows a request.
pub fn captured_request(server: TestServer) -> Result(String, Nil) {
  use request <- result.map(await_request(server))
  guide_output.request(request.method, request.target, request.body)
}

/// `found` with the field labels of `User`, as the guide shows it.
pub fn labelled_users(found: Result(List(User), String)) -> String {
  case found {
    Ok(users) -> "Ok([" <> join(list.map(users, labelled_user), ", ") <> "])"
    Error(message) -> "Error(" <> inspect(message) <> ")"
  }
  |> lines
}

pub fn create_empty_index(
  opensearch: Client,
  index: String,
) -> Result(Nil, String) {
  create_index(opensearch, index, "{}")
  |> replace(Nil)
  |> as_text
}

fn labelled_user(user: User) -> String {
  "User(id: "
  <> inspect(user.id)
  <> ", name: "
  <> inspect(user.name)
  <> ", email: "
  <> inspect(user.email)
  <> ")"
}
