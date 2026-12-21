//// Guide: Searching an index, steps 4 and 5
////
//// Builds a bool query with paging and sorting, with `gleam/json`.

import gleam/json.{
  type Json, bool, int, object, preprocessed_array, string, to_string,
}

/// Books in stock whose title matches `words`, published in `from_year` or
/// later, newest first, one page at a time. `page` counts from 1.
pub fn in_stock_query(
  words: String,
  from_year: Int,
  page: Int,
  per_page: Int,
) -> String {
  let bool_query =
    object([
      #(
        "bool",
        object([
          // `must` clauses decide which books match, and how well
          #("must", preprocessed_array([match("title", string(words))])),
          // `filter` clauses only include or exclude, with no score
          #(
            "filter",
            preprocessed_array([
              term("in_stock", bool(True)),
              at_least("year", int(from_year)),
            ]),
          ),
        ]),
      ),
    ])
  object([
    #("query", bool_query),
    #("from", int({ page - 1 } * per_page)),
    #("size", int(per_page)),
    #("sort", preprocessed_array([newest_first()])),
  ])
  |> to_string
}

fn match(field: String, value: Json) -> Json {
  object([#("match", object([#(field, value)]))])
}

fn term(field: String, value: Json) -> Json {
  object([#("term", object([#(field, value)]))])
}

fn at_least(field: String, value: Json) -> Json {
  object([
    #("range", object([#(field, object([#("gte", value)]))])),
  ])
}

fn newest_first() -> Json {
  object([#("year", object([#("order", string("desc"))]))])
}
