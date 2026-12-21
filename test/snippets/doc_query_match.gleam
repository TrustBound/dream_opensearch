//// Example for the `query.match` doc.

import dream_opensearch/client.{type Client, type OpenSearchError}
import dream_opensearch/document.{search}
import dream_opensearch/query.{match}

// Search for users with "Alice" in the name field
pub fn search_users_named_alice(
  index: String,
  opensearch: Client,
) -> Result(String, OpenSearchError) {
  let name_query = match("name", "Alice")
  search(index, name_query, opensearch)
}
