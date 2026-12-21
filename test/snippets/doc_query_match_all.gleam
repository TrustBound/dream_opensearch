//// Example for the `query.match_all` doc.

import dream_opensearch/client.{type Client, type OpenSearchError}
import dream_opensearch/document.{search}
import dream_opensearch/query.{match_all}

pub fn search_all_users(
  index: String,
  opensearch: Client,
) -> Result(String, OpenSearchError) {
  let all_query = match_all()
  search(index, all_query, opensearch)
}
