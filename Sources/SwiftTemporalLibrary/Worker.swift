// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

public import Logging
public import Temporal

public extension TemporalWorker {
  static func withWorker(
    at opts: ServerOptions,
    on queue: String,
    activityContainer: some ActivityContainer,
    workflows: [any WorkflowDefinition.Type],
  ) throws -> TemporalWorker {
    var configuration = TemporalWorker.Configuration(
      namespace: "default",
      taskQueue: queue,
      instrumentation: .init(serverHostname: opts.address),
    )
    configuration.workerHeartbeatInterval = .seconds(60)

    return try TemporalWorker(
      configuration: configuration,
      transport: .http2NIOPosix(
        target: .dns(host: opts.address, port: opts.port),
        transportSecurity: .plaintext,
      ),
      activityContainers: activityContainer,
      workflows: workflows,
    )
  }

  static func runWorker(
    at opts: ServerOptions,
    on queue: String,
    activityContainer: some ActivityContainer,
    workflows: [any WorkflowDefinition.Type],
    logger: Logger,
  ) async throws {
    let worker = try Self.withWorker(
      at: opts,
      on: queue,
      activityContainer: activityContainer,
      workflows: workflows,
    )

    try await withLogger(logger) { logger in
      logger.info("Running worker")
      do { try await worker.run() } catch is CancellationError {}
    }
  }
}
