// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import ArgumentParser
import LiteLLM
import SwiftTemporalLibrary
import Temporal

struct Client: AsyncParsableCommand {
  static let configuration = CommandConfiguration(commandName: "client")

  @OptionGroup var opts: ServerOptions
  @OptionGroup var gemini: GeminiOptions

  func run() async throws {
    LoggingSystem.bootstrap(StreamLogHandler.standardError)
    let logger = Logger(label: Self.configuration.commandName!)

    let model = gemini.model ?? GeminiOptions.defaultModel
    let result = try await withLogger(logger) { _ in
      try await TemporalClient.connect(
        transport: .http2NIOPosix(
          target: .dns(host: opts.address, port: opts.port),
          transportSecurity: .plaintext,
        ),
        configuration: .init(instrumentation: .init(serverHostname: opts.address)),
      ) { client in
        try await client.executeWorkflow(
          type: HelloWorldWorkflow.self,
          options: .init(id: UUID().uuidString, taskQueue: queue),
          input: .init(model: model, message: "Tell me about recursion in programing."),
        )
      }
    }

    print("Result: \(result)")
  }
}
