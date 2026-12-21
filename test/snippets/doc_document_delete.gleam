//// Example for the `document.delete` doc.

import dream_opensearch/client.{type Client, describe_error}
import dream_opensearch/document.{delete}

pub fn delete_user(opensearch: Client, index: String) -> String {
  case delete(opensearch, index, "123") {
    Ok(_response) -> "Document deleted"
    Error(error) -> "Error: " <> describe_error(error)
  }
}
