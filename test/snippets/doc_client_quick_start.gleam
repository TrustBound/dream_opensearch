//// Example for the `dream_opensearch/client` module doc: quick start.

import dream_opensearch/client.{type Client, type OpenSearchError, new}
import dream_opensearch/document

pub fn create_client() -> Result(Client, OpenSearchError) {
  new("http://localhost:9200")
}

pub fn index_alice(
  index: String,
  opensearch: Client,
) -> Result(String, OpenSearchError) {
  document.index(index, "123", "{\"name\":\"Alice\"}", opensearch)
}
