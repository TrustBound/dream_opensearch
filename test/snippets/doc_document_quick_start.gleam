//// Example for the `dream_opensearch/document` module doc: quick start.

import dream_opensearch/client.{type Client, type OpenSearchError, new}
import dream_opensearch/document
import gleam/json.{object, string, to_string}

pub fn create_client() -> Result(Client, OpenSearchError) {
  new("http://localhost:9200")
}

pub fn index_alice(
  index: String,
  opensearch: Client,
) -> Result(String, OpenSearchError) {
  let user =
    object([
      #("name", string("Alice")),
      #("email", string("alice@example.com")),
    ])
  document.index(index, "123", to_string(user), opensearch)
}
