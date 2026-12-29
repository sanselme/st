// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import ArgumentParser
import Foundation
import GRPCNIOTransportCore
import GRPCNIOTransportHTTP2Posix
import Logging
import ServiceLifecycle
import Temporal
import UnixSignals

let queue = "greeting-queue"

@main
struct EntryPoint: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "quickstart",
    version: "dev",
  )

  @Option(name: .long, help: "The host or IP address to bind the server to")
  var address = "127.0.0.1"

  @Option(name: .long, help: "The port to bind the server to")
  var port = 7233

  func run() async throws {
    LoggingSystem.bootstrap(StreamLogHandler.standardError)
    let logger = Logger(label: "\(Self.configuration.commandName!)")

    let worker = try TemporalWorker(
      configuration: .init(
        namespace: "default",
        taskQueue: queue,
        instrumentation: .init(serverHostname: address),
      ),
      target: .ipv4(address: address, port: port),
      transportSecurity: .plaintext,
      activityContainers: GreetingActivities(),
      workflows: [GreetingWorkflow.self],
    )

    let client = try TemporalClient(
      target: .ipv4(address: address, port: port),
      transportSecurity: .plaintext,
      configuration: .init(instrumentation: .init(serverHostname: address)),
    )

    let serviceGroup = ServiceGroup(
      services: [worker, client],
      gracefulShutdownSignals: [.sigterm, .sigint],
      logger: logger,
    )

    // Run a worker and a client until the workflow completes, then shuts both down
    try await withThrowingTaskGroup { group in
      group.addTask {
        do {
          try await serviceGroup.run()
        } catch is CancellationError {
          // TemporalWorker cancels its inner task group on graceful shutdown and rethrows
          // the resulting CancellationError. We trigger that shutdown ourselves below, so
          // treat it as a normal exit.
        }
      }

      try await Task.sleep(for: .seconds(1))
      logger.info("Executing workflow")
      let result = try await client.executeWorkflow(
        type: GreetingWorkflow.self,
        options: .init(id: UUID().uuidString, taskQueue: queue),
        input: "World",
      )

      print(result)  // "Hello, World!"

      await serviceGroup.triggerGracefulShutdown()
      try await group.waitForAll()
    }
  }
}
