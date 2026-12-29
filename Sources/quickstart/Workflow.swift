// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import Temporal

@Workflow
struct GreetingWorkflow {
  mutating func run(context: WorkflowContext<Self>, input: String) async throws -> String {
    return try await context.executeActivity(
      GreetingActivities.Activities.SayHello.self,
      options: .init(scheduleToCloseTimeout: .seconds(30)),
      input: input,
    )
  }
}
