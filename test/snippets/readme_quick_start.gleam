//// README: Quick Start
////
//// Creates a client, then indexes, searches for and deletes one user.

import dream_opensearch/client.{type Client, type OpenSearchError, new}
import dream_opensearch/document.{delete, index, search}
import dream_opensearch/query.{match}
import gleam/json.{object, string, to_string}

// Create client
pub fn create_client() -> Result(Client, OpenSearchError) {
  new("http://localhost:9200")
}

// Index a document
pub fn index_alice(opensearch: Client) -> Result(String, OpenSearchError) {
  let user =
    object([
      #("name", string("Alice")),
      #("email", string("alice@example.com")),
    ])
  index(opensearch, "users", "123", to_string(user))
}

// Search documents
pub fn search_for_alice(opensearch: Client) -> Result(String, OpenSearchError) {
  let search_query = match("name", "Alice")
  search(opensearch, "users", search_query)
}

// Delete document
pub fn delete_alice(opensearch: Client) -> Result(String, OpenSearchError) {
  delete(opensearch, "users", "123")
}
