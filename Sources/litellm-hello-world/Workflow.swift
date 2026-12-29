// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import LiteLLM
import Temporal

@Workflow
struct HelloWorldWorkflow {
  func run(context: WorkflowContext<Self>, input: HelloWorldWorkflowInput) async throws -> String {
    let messages: [LLMMessage] = [
      .init(role: .system, content: .text("You only respond in haikus.")),
      .init(role: .user, content: .text(input.message)),
    ]

    let response = try await context.executeActivity(
      LiteLLMActivities.Activities.Create.self,
      options: .init(scheduleToCloseTimeout: .seconds(30)),
      // LiteLLM allows to switch between models easily
      // model="gpt-4o-mini"
      input: .init(model: input.model, messages: messages),
    )

    guard let content = response.message.content?.textValue else {
      throw ApplicationError(message: "Invalid response structure from LiteLLM")
    }

    return content
  }
}

// MARK: - Workflow Input

extension HelloWorldWorkflow {
  struct HelloWorldWorkflowInput: Codable, Sendable {
    let model: String
    let message: String
  }
}
