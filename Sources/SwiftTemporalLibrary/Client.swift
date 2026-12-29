// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

public import Temporal
import Logging

public extension TemporalClient {
  static func withClient<Result: Sendable>(
    at opts: ServerOptions,
    _ body: (TemporalClient) async throws -> sending Result,
  ) async throws -> sending Result {
    try await TemporalClient.connect(
      transport: .http2NIOPosix(
        target: .dns(host: opts.address, port: opts.port),
        transportSecurity: .plaintext,
      ),
      configuration: .init(instrumentation: .init(serverHostname: opts.address)),
      body,
    )
  }
}
