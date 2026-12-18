//// Guide: Handling errors, step 2
////
//// Tells a missing index from a missing document by the cause of a
//// `NotFound`.

import dream_errors.{type Error, NotFound}
import dream_opensearch/client.{type OpenSearchError}
import snippets/guide_handling_errors_classify.{
  type ErrorDetails, ErrorDetails, error_details,
}

/// True when a `NotFound` comes from a missing index, and not from a
/// missing document. A missing index means that the app is set up wrong.
pub fn is_missing_index(error: Error(OpenSearchError)) -> Bool {
  case error {
    NotFound(cause:, ..) -> names_missing_index(error_details(cause))
    _ -> False
  }
}

fn names_missing_index(details: Result(ErrorDetails, Nil)) -> Bool {
  case details {
    Ok(ErrorDetails(error_type: "index_not_found_exception", ..)) -> True
    _ -> False
  }
}
