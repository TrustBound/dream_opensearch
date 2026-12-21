//// Example for the `dream_opensearch/query` module doc: a custom query.

import gleam/json.{object, preprocessed_array, string, to_string}

pub fn build_bool_query() -> String {
  object([
    #(
      "query",
      object([
        #(
          "bool",
          object([
            #(
              "must",
              preprocessed_array([
                object([
                  #("match", object([#("name", string("Alice"))])),
                ]),
              ]),
            ),
          ]),
        ),
      ]),
    ),
  ])
  |> to_string()
}
