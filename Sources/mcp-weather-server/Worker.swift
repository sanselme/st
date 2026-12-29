// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import ArgumentParser
import Logging
import SwiftTemporalLibrary
import Temporal

struct Worker: AsyncParsableCommand {
  static let configuration = CommandConfiguration(commandName: "worker")

  @OptionGroup var opts: ServerOptions

  func run() async throws {
    LoggingSystem.bootstrap(StreamLogHandler.standardError)
    let logger = Logger(label: Self.configuration.commandName!)

    try await TemporalWorker.runWorker(
      at: opts,
      on: queue,
      activityContainer: WeatherActivities(),
      workflows: [
        GetAlers.self,
        GetForecast.self,
      ],
      logger: logger,
    )
  }
}
