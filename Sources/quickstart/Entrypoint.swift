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

    let worker = try TemporalWorker.withWorker(
      at: opts,
      on: queue,
      activityContainer: GreetingActivities(),
      workflows: [GreetingWorkflow.self],
    )

    // Runs a worker and a client until the workflow completes, then shuts both down.
    try await withLogger(logger) { logger in
      try await withThrowingTaskGroup(of: String?.self) { group in
        group.addTask {
          logger.info("Running worker")
          do { try await worker.run() } catch is CancellationError {}
          return nil
        }

        group.addTask {
          try await TemporalClient.withClient(at: opts) { client in
            logger.info("Executing workflow")
            return try await client.executeWorkflow(
              type: GreetingWorkflow.self,
              options: .init(id: UUID().uuidString, taskQueue: queue),
              input: "World",
            )
          }
        }

        for try await result in group {
          if let result {
            print(result)  // "Hello, World!"
            group.cancelAll()
          }
        }
      }
    }
  }
}
