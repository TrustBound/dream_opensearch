//// The real OpenSearch that the tests run against.
////
//// `make search-up` starts it from `docker-compose.yml`. The base URLs come
//// from the environment, with the ports of that file as the defaults:
////
//// - `OPENSEARCH_URL` (default `http://localhost:9201`): the node with the
////   security plugin off, for almost every test.
//// - `OPENSEARCH_SECURED_URL` (default `http://localhost:9202`): the node
////   with the security plugin on, for the tests of HTTP Basic
////   authentication. Its admin password is `secured_admin_password`.
////
//// Each test gets its own index name from `index_name`, and `with_index`
//// deletes that index after the test. So the tests can run in any order and
//// at the same time.

import dream_http_client/client.{
  get_host, get_path, get_port, get_scheme, host, scheme,
} as http_client
import dream_http_client/recorder.{
  type Mode, type Recorder, Playback, Record, start,
}
import dream_opensearch/client.{type Client}
import dream_opensearch/document.{delete_index}
import gleam/dynamic/decode.{at}
import gleam/http.{Get, Http, Post, scheme_to_string}
import gleam/int
import gleam/io.{println_error}
import gleam/json
import gleam/list.{each}
import gleam/option.{None, Some}
import gleam/result.{map, map_error, replace, replace_error, try, unwrap}
import gleam/string.{split_once}
import gleam/uri.{Uri, percent_encode}

/// The base URL of the node with the security plugin off.
pub fn base_url() -> String {
  environment_value("OPENSEARCH_URL", "http://localhost:9201")
}

/// The base URL of the node with the security plugin on, with no user name
/// and no password in it.
pub fn secured_base_url() -> String {
  environment_value("OPENSEARCH_SECURED_URL", "http://localhost:9202")
}

/// The mode of the recorder of the recorded tests: `Record` when the
/// environment variable `RECORD_OPENSEARCH` is `true`, which sends the
/// requests to the node at `http://localhost:9201` and writes the
/// recordings again, and `Playback` otherwise, which needs no cluster.
pub fn recorder_mode() -> Mode {
  case environment_value("RECORD_OPENSEARCH", "false") {
    "true" -> Record
    _ -> Playback
  }
}

/// A client from a base request for `http://localhost:9201` with a
/// recorder in `mode` on the recordings in `directory`. Returns the
/// recorder too, so the test can stop it.
pub fn recorded_client(
  directory: String,
  mode: Mode,
) -> Result(#(Client, Recorder), String) {
  use started <- map(
    recorder.new()
    |> recorder.directory(directory)
    |> recorder.mode(mode)
    |> start,
  )
  let opensearch =
    http_client.new()
    |> scheme(Http)
    |> host("localhost")
    |> http_client.port(9201)
    |> http_client.recorder(started)
    |> client.create_from_request
  #(opensearch, started)
}

/// A client for the node with the security plugin off.
pub fn client() -> Client {
  let assert Ok(opensearch) = client.new(base_url())
    as "OPENSEARCH_URL is not a URL that client.new can use"
  opensearch
}

/// A client for `url`. Stops the test with a message when `client.new`
/// cannot use the URL.
pub fn client_for(url: String) -> Client {
  let assert Ok(opensearch) = client.new(url)
    as "client.new cannot use the base URL of the test"
  opensearch
}

/// The base URL that the base request of `opensearch` stands for: the
/// scheme, the host, the port when it is set, and the path prefix. It has
/// no user name and no password.
pub fn base_url_of(opensearch: Client) -> String {
  let base = client.base_request(opensearch)
  let port = case get_port(base) {
    Some(port) -> ":" <> int.to_string(port)
    None -> ""
  }
  scheme_to_string(get_scheme(base))
  <> "://"
  <> get_host(base)
  <> port
  <> get_path(base)
}

/// A new index name that starts with `prefix`, for example
/// `books_1763891234567890_12`. No other call returns the same name.
pub fn index_name(prefix: String) -> String {
  prefix <> "_" <> unique_suffix()
}

/// Runs `test_body` with a client and a new index name that starts with
/// `prefix`, then deletes that index. Returns the result of `test_body`, or
/// the error of the delete when the index could not be deleted. An index
/// that `test_body` never created is not an error.
pub fn with_index(
  prefix: String,
  test_body: fn(Client, String) -> Result(value, String),
) -> Result(value, String) {
  let opensearch = client()
  use index <- with_index_on(prefix, opensearch)
  test_body(opensearch, index)
}

/// Like `with_index`, on the cluster of `opensearch`, which also deletes
/// the index.
pub fn with_index_on(
  prefix: String,
  opensearch: Client,
  run test_body: fn(String) -> Result(value, String),
) -> Result(value, String) {
  let index = index_name(prefix)
  let outcome = test_body(index)
  use Nil <- try(delete_index_if_present(index, opensearch))
  outcome
}

/// Like `with_index`, with two index names.
pub fn with_two_indexes(
  prefix: String,
  test_body: fn(Client, String, String) -> Result(value, String),
) -> Result(value, String) {
  use opensearch, first <- with_index(prefix)
  use second <- with_index_on(prefix, opensearch)
  test_body(opensearch, first, second)
}

/// A client for the secured node, as `admin` with the right password.
pub fn secured_admin_client() -> Result(Client, String) {
  secured_client("admin", secured_admin_password)
}

/// A client for the secured node with this user name and password, put in
/// the base URL percent-encoded.
pub fn secured_client(
  user: String,
  password: String,
) -> Result(Client, String) {
  use parsed <- try(
    uri.parse(secured_base_url())
    |> replace_error("OPENSEARCH_SECURED_URL cannot be parsed"),
  )
  let userinfo = percent_encode(user) <> ":" <> percent_encode(password)
  client.new(uri.to_string(Uri(..parsed, userinfo: Some(userinfo))))
  |> map_error(client.format_error)
}

/// Makes the documents indexed so far in `index` visible to search.
pub fn refresh(index: String, opensearch: Client) -> Result(Nil, String) {
  client.run_request(Post, "/" <> index <> "/_refresh", "", opensearch)
  |> replace(Nil)
  |> map_error(client.format_error)
}

/// The `error.type` of an OpenSearch error body.
pub fn error_type(body: String) -> Result(String, Nil) {
  json.parse(body, at(["error", "type"], decode.string))
  |> replace_error(Nil)
}

/// The `error.type` of the body and the status of a `Rejected` error, for
/// example `Ok(#("index_not_found_exception", 404))`. `Error(Nil)` for any
/// other error, or a body with no `error.type`.
pub fn error_type_and_status(
  error: client.OpenSearchError,
) -> Result(#(String, Int), Nil) {
  case error {
    client.Rejected(status:, body:) ->
      error_type(body) |> map(fn(error_type) { #(error_type, status) })
    _ -> Error(Nil)
  }
}

/// The body in the text that `client.format_error` makes of a `Rejected`
/// error, or the whole text for any other error.
pub fn described_body(text: String) -> String {
  case text {
    "OpenSearch rejected the request with status " <> rest ->
      split_once(rest, ": ")
      |> map(fn(parts) { parts.1 })
      |> unwrap(text)
    _ -> text
  }
}

/// Like `error_type_and_status`, for the text that `client.format_error`
/// makes of a `Rejected` error.
pub fn described_type_and_status(text: String) -> Result(#(String, Int), Nil) {
  case text {
    "OpenSearch rejected the request with status " <> rest -> {
      use #(status, body) <- try(split_once(rest, ": "))
      use status <- try(int.parse(status))
      error_type_and_status(client.Rejected(status:, body:))
    }
    _ -> Error(Nil)
  }
}

/// The error of `outcome` as the text of `client.format_error`, for the
/// tests that collect errors of more than one kind as text.
pub fn as_text(
  outcome: Result(value, client.OpenSearchError),
) -> Result(value, String) {
  map_error(outcome, client.format_error)
}

/// The error of `outcome` as the body of a `Rejected` error, and any other
/// error as the text of `client.format_error`.
pub fn rejected_body(
  outcome: Result(value, client.OpenSearchError),
) -> Result(value, String) {
  map_error(outcome, fn(error) {
    case error {
      client.Rejected(body:, ..) -> body
      _ -> client.format_error(error)
    }
  })
}

/// Stops the test run with a clear message when the cluster does not
/// answer. Call it before the tests start.
pub fn require_cluster() -> Nil {
  case client.run_request(Get, "/", "", client()) {
    Ok(_) -> Nil
    Error(error) -> stop_without_cluster(client.format_error(error))
  }
}

/// The admin password of the secured node in `docker-compose.yml`. It is a
/// made-up value for tests, with the characters `:`, `@` and `/`, which a
/// URL must percent-encode.
pub const secured_admin_password = "Test:P@ss/w0rd!"

@external(erlang, "opensearch_cluster_ffi", "environment_value")
fn environment_value(name: String, default: String) -> String

@external(erlang, "opensearch_cluster_ffi", "unique_suffix")
fn unique_suffix() -> String

@external(erlang, "opensearch_cluster_ffi", "halt")
fn halt(status: Int) -> Nil

fn delete_index_if_present(
  index: String,
  opensearch: Client,
) -> Result(Nil, String) {
  case delete_index(index, opensearch) {
    Ok(_) -> Ok(Nil)
    Error(client.Rejected(body:, ..)) -> accept_missing_index(body)
    Error(error) -> Error(client.format_error(error))
  }
}

fn accept_missing_index(body: String) -> Result(Nil, String) {
  case error_type(body) {
    Ok("index_not_found_exception") -> Ok(Nil)
    Ok(_) | Error(Nil) -> Error(body)
  }
}

fn stop_without_cluster(message: String) -> Nil {
  each(
    [
      "",
      "The tests need OpenSearch at "
        <> base_url()
        <> ", and it did not answer:",
      "  " <> message,
      "Start it with `make search-up` (Docker), or set OPENSEARCH_URL and",
      "OPENSEARCH_SECURED_URL to a running cluster. Stop it with `make search-down`.",
      "",
    ],
    println_error,
  )
  halt(1)
}
