//// Example for the `document.delete_index` doc.

import dream_opensearch/client.{type Client, format_error}
import dream_opensearch/document.{delete_index}

pub fn delete_old_index(index: String, opensearch: Client) -> String {
  case delete_index(index, opensearch) {
    Ok(_response) -> "Index deleted"
    Error(error) -> "Error: " <> format_error(error)
  }
}
