//// Example for the `document.delete_index` doc.

import dream_opensearch/client.{type Client, describe_error}
import dream_opensearch/document.{delete_index}

pub fn delete_old_index(opensearch: Client, index: String) -> String {
  case delete_index(opensearch, index) {
    Ok(_response) -> "Index deleted"
    Error(error) -> "Error: " <> describe_error(error)
  }
}
