//// Example for the `client.base_request` doc.

import dream_http_client/client.{get_host} as _
import dream_opensearch/client.{type Client, base_request}

pub fn host_of(opensearch: Client) -> String {
  get_host(base_request(opensearch))
}
