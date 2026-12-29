// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import Temporal

@ActivityContainer
struct GreetingActivities {
  @Activity
  func sayHello(input: String) -> String {
    "Hello, \(input)!"
  }
}
