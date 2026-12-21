//// Example for the `document.index` doc.

import dream_opensearch/client.{type Client, describe_error}
import dream_opensearch/document
import gleam/json.{object, string, to_string}

pub fn index_alice(opensearch: Client, index: String) -> String {
  let user =
    object([
      #("name", string("Alice")),
      #("email", string("alice@example.com")),
    ])

  case document.index(opensearch, index, "123", to_string(user)) {
    Ok(_response) -> "Indexed successfully"
    Error(error) -> "Error: " <> describe_error(error)
  }
}
