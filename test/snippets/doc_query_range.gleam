//// Example for the `query.range` doc.

import dream_opensearch/client.{type Client, type OpenSearchError}
import dream_opensearch/document.{search}
import dream_opensearch/query.{range}

// Find products with price between 10 and 100
pub fn search_products_by_price(
  index: String,
  opensearch: Client,
) -> Result(String, OpenSearchError) {
  let price_query = range("price", "10", "100")
  search(index, price_query, opensearch)
}
