//// Example for the `document.index` doc.

import dream_opensearch/client.{type Client, format_error}
import dream_opensearch/document
import gleam/json.{object, string, to_string}

pub fn index_alice(index: String, opensearch: Client) -> String {
  let user =
    object([
      #("name", string("Alice")),
      #("email", string("alice@example.com")),
    ])

  case document.index(index, "123", to_string(user), opensearch) {
    Ok(_response) -> "Indexed successfully"
    Error(error) -> "Error: " <> format_error(error)
  }
}
