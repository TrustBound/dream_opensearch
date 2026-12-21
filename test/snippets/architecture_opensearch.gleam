//// Architecture reference: dream_opensearch
////
//// Creates a client and indexes one log document.

import dream_opensearch/client.{type Client, type OpenSearchError, new}
import dream_opensearch/document
import gleam/json.{object, string, to_string}

pub fn create_client() -> Result(Client, OpenSearchError) {
  new("http://localhost:9200")
}

pub fn index_log_entry(
  index: String,
  message: String,
  opensearch: Client,
) -> Result(String, OpenSearchError) {
  let document_json =
    object([#("message", string(message))])
    |> to_string()
  document.index(index, "doc-id-123", document_json, opensearch)
}
