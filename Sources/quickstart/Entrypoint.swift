// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import ArgumentParser
import Logging
import SwiftTemporalLibrary
import Temporal

let queue = "greeting-queue"

@main
struct EntryPoint: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "quickstart",
    version: "dev",
  )

  @OptionGroup var opts: ServerOptions

  func run() async throws {
    LoggingSystem.bootstrap(StreamLogHandler.standardError)
    let logger = Logger(label: Self.configuration.commandName!)

    var configuration = TemporalWorker.Configuration(
      namespace: "default",
      taskQueue: queue,
      instrumentation: .init(serverHostname: opts.address),
    )
    configuration.workerHeartbeatInterval = .seconds(60)

    let worker = try TemporalWorker(
      configuration: configuration,
      transport: .http2NIOPosix(
        target: .dns(host: opts.address, port: opts.port),
        transportSecurity: .plaintext,
      ),
      activityContainers: GreetingActivities(),
      workflows: [GreetingWorkflow.self],
    )

    // Runs a worker and a client until the workflow completes, then shuts both down.
    try await withLogger(logger) { logger in
      try await withThrowingTaskGroup { group in
        group.addTask {
          logger.info("Running worker")
          do { try await worker.run() } catch is CancellationError {}
        }

        let result = try await TemporalClient.connect(
          transport: .http2NIOPosix(
            target: .dns(host: opts.address, port: opts.port),
            transportSecurity: .plaintext,
          ),
          configuration: .init(instrumentation: .init(serverHostname: opts.address)),
        ) { client in
          logger.info("Executing workflow")
          return try await client.executeWorkflow(
            type: GreetingWorkflow.self,
            options: .init(id: UUID().uuidString, taskQueue: queue),
            input: "World",
          )
        }

        print(result)  // "Hello, World!"

        group.cancelAll()
        try await group.waitForAll()
      }
    }
  }
}
