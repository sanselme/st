// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

public import ArgumentParser

public struct ServerOptions: ParsableArguments {
  @Option(name: .long, help: "The host or IP address of the Temporal server to connect to")
  public var address = "127.0.0.1"

  @Option(name: .long, help: "The port of the Temporal server to connect to")
  public var port = 7233

  /// Creates options populated with their default values.
  ///
  /// Declared explicitly because the synthesized initializer is `internal`,
  /// while `ParsableArguments` requires a `public init()`.
  public init() {}
}

// SAFETY: `ServerOptions` only stores a `String` and an `Int`. ArgumentParser's
// `@Option` wrapper isn't annotated `Sendable`, so the conformance is unchecked,
// but the parsed values are never mutated after parsing.
extension ServerOptions: @unchecked Sendable {}
