// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import ArgumentParser

public struct ServerOptions: ParsableArguments {
  @Option(name: .long, help: "The host or IP address of the Temporal server to connect to")
  public var address = "127.0.0.1"

  @Option(name: .long, help: "The port to bind the server to")
  public var port = 7233

  /// Creates options populated with their default values.
  ///
  /// Declared explicitly because the synthesized initializer is `internal`,
  /// while `ParsableArguments` requires a `public init()`.
  public init() {}
}
