//// Example for the `document.search` doc.

import dream_opensearch/client.{type Client, type OpenSearchError}
import dream_opensearch/document.{search}
import dream_opensearch/query.{match}

pub fn search_for_alice(
  index: String,
  opensearch: Client,
) -> Result(String, OpenSearchError) {
  let name_query = match("name", "Alice")
  search(index, name_query, opensearch)
}
