// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import ArgumentParser
import SwiftTemporalLibrary

let queue = "hello-world-task-queue"

@main
struct Entrypoint: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "litellm-hello-world",
    version: "dev",
    subcommands: [Worker.self, Client.self],
    defaultSubcommand: Worker.self,
  )
}

// MARK: - LiteLLM Options

struct GeminiOptions: ParsableArguments {
  static let defaultModel = "gemini-3.5-flash-lite"

  @Option(name: .customLong("gemini-api-key"), help: "The Gemini API key (required for worker)")
  var apiKey: String?

  @Option(name: .customLong("gemini-model"), help: "The Gemini model")
  var model: String?

  func validate() throws {
    for (name, value) in [
      ("gemini-api-key", apiKey),
      ("gemini-model", model),
    ] where value?.allSatisfy(\.isWhitespace) == true {
      throw ValidationError("\(name) must not be empty.")
    }
  }
}
