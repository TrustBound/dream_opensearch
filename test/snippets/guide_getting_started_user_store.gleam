//// Guide: Getting started, steps 2 to 5
////
//// A small store of users in an index: save, find and delete.

import dream_opensearch/client.{
  type Client, type OpenSearchError, Rejected, describe_error, new, send_request,
}
import dream_opensearch/document.{delete, search}
import dream_opensearch/query.{match}
import gleam/dynamic/decode.{type Decoder, at, field, list, subfield, success}
import gleam/http.{Post}
import gleam/io.{println}
import gleam/json.{object, parse, to_string}
import gleam/result.{map_error, replace, replace_error, try}
import gleam/string.{inspect}

pub type User {
  User(id: String, name: String, email: String)
}

/// Stores `user` under its ID in `index`. Saving the same ID again
/// replaces the user.
pub fn save_user(
  opensearch: Client,
  index: String,
  user: User,
) -> Result(Nil, OpenSearchError) {
  let body =
    object([
      #("name", json.string(user.name)),
      #("email", json.string(user.email)),
    ])
    |> to_string
  document.index(opensearch, index, user.id, body)
  |> replace(Nil)
}

/// Finds the users whose name matches `name`, best match first.
pub fn find_users_by_name(
  opensearch: Client,
  index: String,
  name: String,
) -> Result(List(User), String) {
  use body <- try(
    search(opensearch, index, match("name", name))
    |> map_error(describe_error),
  )
  users_from_response(body)
}

/// Reads the users out of the body of a search response.
pub fn users_from_response(body: String) -> Result(List(User), String) {
  parse(body, at(["hits", "hits"], list(user_hit())))
  |> replace_error("Unexpected search response: " <> body)
}

/// Deletes the user with `id`. A user that is not there is not an error.
pub fn delete_user(
  opensearch: Client,
  index: String,
  id: String,
) -> Result(Nil, OpenSearchError) {
  case delete(opensearch, index, id) {
    Ok(_response) -> Ok(Nil)
    Error(Rejected(status: 404, body:)) -> ignore_not_found(body)
    Error(error) -> Error(error)
  }
}

/// Makes the documents indexed so far in `index` visible to search.
pub fn refresh(
  opensearch: Client,
  index: String,
) -> Result(Nil, OpenSearchError) {
  send_request(opensearch, Post, "/" <> index <> "/_refresh", "")
  |> replace(Nil)
}

pub fn main() -> Nil {
  new("http://localhost:9200")
  |> map_error(describe_error)
  |> try(save_and_find(_, "users"))
  |> inspect
  |> println
}

/// Saves Alice, makes her visible to search, and finds her by name.
pub fn save_and_find(
  opensearch: Client,
  index: String,
) -> Result(List(User), String) {
  let alice = User(id: "123", name: "Alice", email: "alice@example.com")
  let saved = {
    use Nil <- try(save_user(opensearch, index, alice))
    refresh(opensearch, index)
  }
  use Nil <- try(map_error(saved, describe_error))
  find_users_by_name(opensearch, index, "alice")
}

fn user_hit() -> Decoder(User) {
  use id <- field("_id", decode.string)
  use name <- subfield(["_source", "name"], decode.string)
  use email <- subfield(["_source", "email"], decode.string)
  success(User(id:, name:, email:))
}

fn ignore_not_found(body: String) -> Result(Nil, OpenSearchError) {
  case parse(body, at(["result"], decode.string)) {
    Ok("not_found") -> Ok(Nil)
    _ -> Error(Rejected(status: 404, body:))
  }
}
