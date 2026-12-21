//// Example for the `document.create_index` doc.

import dream_opensearch/client.{type Client, type OpenSearchError}
import dream_opensearch/document.{create_index}
import gleam/json.{object, string, to_string}

pub fn create_users_index(
  index: String,
  opensearch: Client,
) -> Result(String, OpenSearchError) {
  let mapping =
    object([
      #(
        "mappings",
        object([
          #(
            "properties",
            object([
              #("name", object([#("type", string("text"))])),
              #("email", object([#("type", string("keyword"))])),
            ]),
          ),
        ]),
      ),
    ])
  create_index(index, to_string(mapping), opensearch)
}
