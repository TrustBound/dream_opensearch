//// Example for the `document.delete` doc.

import dream_opensearch/client.{type Client, format_error}
import dream_opensearch/document.{delete}

pub fn delete_user(index: String, opensearch: Client) -> String {
  case delete(index, "123", opensearch) {
    Ok(_response) -> "Document deleted"
    Error(error) -> "Error: " <> format_error(error)
  }
}
