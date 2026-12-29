// swift-tools-version: 6.4

import PackageDescription

let settings: [SwiftSetting] = [
  .strictMemorySafety(),
  .enableUpcomingFeature("ExistentialAny"),
  .enableUpcomingFeature("InternalImportsByDefault"),
  .enableUpcomingFeature("MemberImportVisibility"),
  .treatWarning("StrictMemorySafety", as: .error),
]

var targets: [Target] = [
  executable(name: "quickstart"),
  executable(
    name: "litellm-hello-world",
    dependencies: [
      .product(name: "LiteLLM", package: "swift-litellm")
    ],
  ),
  executable(
    name: "mcp-weather-server",
    dependencies: [
      .product(name: "AsyncHTTPClient", package: "async-http-client"),
      .product(name: "MCP", package: "swift-sdk"),
      .product(name: "SwiftAISDK", package: "swift-ai-sdk"),
    ],
  ),

  // MARK: - Library

  .target(
    name: "SwiftTemporalLibrary",
    dependencies: [
      .product(name: "ArgumentParser", package: "swift-argument-parser"),
      .product(name: "Logging", package: "swift-log"),
      .product(name: "Temporal", package: "swift-temporal-sdk"),
    ],
    swiftSettings: settings,
  ),
]

// MARK: - Package

let package = Package(
  name: "swift-temporal-demo",
  platforms: [.macOS(.v15)],
  dependencies: [
    .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.8.2"),
    .package(url: "https://github.com/apple/swift-log.git", from: "1.17.2"),
    .package(url: "https://github.com/apple/swift-temporal-sdk.git", from: "1.5.0"),
    .package(url: "https://github.com/swift-server/async-http-client.git", from: "1.37.0"),
    .package(url: "https://github.com/modelcontextprotocol/swift-sdk.git", from: "0.12.1"),
    .package(url: "https://github.com/intelc/swift-litellm.git", branch: "main"),
    .package(url: "https://github.com/teunlao/swift-ai-sdk.git", from: "0.20.0"),
  ],
  targets: targets,
  swiftLanguageModes: [.v6],
)

// MARK: - Helpers

func executable(
  name: String,
  dependencies: [Target.Dependency] = [],
) -> Target {
  // Strict memory safety is enabled here: the Temporal `@Workflow` macro expands each stored
  // property of the workflow struct into `nonisolated(unsafe)` storage that triggers
  // "Expression uses unsafe constructs" errors in generated code we cannot annotate.
  // Workflows without stored properties (e.g. quickstart) are unaffected. Re-enable once
  // swift-temporal-sdk fixes it. If a new target hits this, split its `@Workflow` types
  // into a small non-strict library target instead of opting out the whole executable.
  return .executableTarget(
    name: name,
    dependencies: dependencies + [
      .target(name: "SwiftTemporalLibrary")
    ],
    swiftSettings: settings,
  )
}
