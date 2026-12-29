// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import AISDKProvider
import AsyncHTTPClient
import Logging
import SwiftTemporalLibrary
import Temporal

// External calls happen via Activities
@ActivityContainer
struct WeatherActivities {
  /// Make a request to the NWS API with proper error handling.
  @Activity
  func makeNWSRequest(url: String) async throws -> JSONValue? {
    var request = HTTPClientRequest(url: url)
    request.headers.add(name: "User-Agent", value: userAgent)
    request.headers.add(name: "Accept", value: "application/geo+json")

    let response = try await HTTPClient.shared.execute(
      request,
      timeout: .seconds(30),
      logger: Logger.current,
    )

    if response.status == .ok {
      // NSW payload are small; cap the buffered body at 1MiB.
      let body = try await response.body.collect(upTo: 1024 * 1024)
      return try JSONDecoder().decode(JSONValue.self, from: body)
    }

    return nil
  }
}
