//// Example for the `query.term` doc.

import dream_opensearch/client.{type Client, type OpenSearchError}
import dream_opensearch/document.{search}
import dream_opensearch/query.{term}

// Find all users with status "active"
pub fn search_active_users(
  opensearch: Client,
  index: String,
) -> Result(String, OpenSearchError) {
  let status_query = term("status", "active")
  search(opensearch, index, status_query)
}
