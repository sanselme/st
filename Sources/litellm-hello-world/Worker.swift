// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import ArgumentParser
import LiteLLM
import Logging
import SwiftTemporalLibrary
import Temporal

struct Worker: AsyncParsableCommand {
  static let configuration = CommandConfiguration(commandName: "worker")

  @OptionGroup var opts: ServerOptions
  @OptionGroup var gemini: GeminiOptions

  func run() async throws {
    LoggingSystem.bootstrap(StreamLogHandler.standardError)
    let logger = Logger(label: Self.configuration.commandName!)

    let model = gemini.model ?? GeminiOptions.defaultModel
    guard let apiKey = gemini.apiKey else {
      throw ApplicationError(message: "Missing Gemini API key")
    }

    let client: LiteLLMClient = .init(
      models: [model: .gemini(model: model)],
      // Temporal best practice: disable LiteLLM retries and let Temporal handle them
      retryPolicy: .init(maxRetries: 0),
    ) { _, _ in apiKey }

    try await TemporalWorker
      .runWorker(
        at: opts,
        on: queue,
        activityContainer: LiteLLMActivities(client: client),
        workflows: [HelloWorldWorkflow.self],
        logger: logger,
      )
  }
}
