// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import ArgumentParser
import Logging
import MCP
import SwiftTemporalLibrary
import Temporal

struct WeatherMCP: AsyncParsableCommand {
  static let configuration = CommandConfiguration(commandName: "weathermcp")

  @OptionGroup var opts: ServerOptions

  func run() async throws {
    LoggingSystem.bootstrap(StreamLogHandler.standardError)
    let logger = Logger(label: Self.configuration.commandName!)

    let transport = StdioTransport(logger: logger)
    let server = Server(
      name: "mcp-weather-server",
      version: "dev",
      capabilities: .init(
        logging: .init(),
        tools: .init(listChanged: true),
      ),
    )

    // Temporal client setup (once, then reuse)
    try await TemporalClient.withClient(at: opts) { client in
      // Initialize MCP server
      try await server.start(transport: transport)

      await server.withMethodHandler(ListTools.self) { _ in
        .init(tools: [
          Tool(
            name: "alerts",
            description: "Get weather alerts for a US state.",
            inputSchema: [
              "type": "object",
              "properties": [
                "state": ["type": "string", "description": "Two-letter US state code (e.g. CA, NY)"]
              ],
              "required": ["state"],
            ],
          ),
          Tool(
            name: "forecast",
            description: "Get weather forcast for a location.",
            inputSchema: [
              "type": "object",
              "properties": [
                "latitude": ["type": "number", "description": "Latitude of the location"],
                "longitude": ["type": "number", "description": "Longitude of the location"],
              ],
              "required": ["latitude", "longitude"],
            ],
          ),
        ])
      }

      await server.withMethodHandler(CallTool.self) { params in
        switch params.name {
        case "alerts":
          guard let state = params.arguments?["state"]?.stringValue else {
            throw MCPError.invalidParams("Missing or invalid 'state' argument")
          }
          let content = try await getAlerts(client: client, taskQueue: queue, state: state)
          return .init(content: [.text(text: content, annotations: nil, _meta: nil)])
        case "forecast":
          guard let latitudeValue = params.arguments?["latitude"],
            let longitudeValue = params.arguments?["longitude"],
            let latitude = Double(latitudeValue),
            let longitude = Double(longitudeValue)
          else {
            throw MCPError.invalidParams("Missing or invalid 'latitude'/'longitude' arguments")
          }
          let content = try await getForecast(
            client: client,
            taskQueue: queue,
            latitude: latitude,
            longitude: longitude,
          )
          return .init(content: [.text(text: content, annotations: nil, _meta: nil)])
        default:
          return .init(
            content: [.text(text: "Unknown tool", annotations: nil, _meta: nil)],
            isError: true,
          )
        }
      }

      // `start` return immediately; block until stdio transport cloese, otherwise the
      // Temporal client it torn down and the process exits.
      await server.waitUntilCompleted()
    }
  }
}

// MARK: - Helpers

/// Get weather alerts for a US state.
///
/// - Parameters:
///   - client: The temporal client
///   - state: Two-letter US state (e.g. CA, NY)
private func getAlerts(client: TemporalClient, taskQueue: String, state: String) async throws -> String {
  // The business logic has been moved into the Temporal Workflow, the MCP tool kick off the Workflow
  return try await client.startWorkflow(
    type: GetAlers.self,
    options: .init(
      id: "alerts-\(state.lowercased())-\(UUID().uuidString)",
      taskQueue: taskQueue,
    ),
    input: state,
  ).result()
}

/// Get weather forecast for a location.
///
/// - Parameters:
///   - client: The temporal client
///   - latitude: Latitude of the location
///   - longitude: Logitude of the location
private func getForecast(
  client: TemporalClient,
  taskQueue: String,
  latitude: Double,
  longitude: Double,
) async throws -> String {
  // The business logic has been moved into the Temporal Workflow, the MCP tool kicks off the Workflow
  return try await client.startWorkflow(
    type: GetForecast.self,
    options: .init(
      id: "forecast-\(latitude)-\(longitude)-\(UUID().uuidString)",
      taskQueue: taskQueue,
    ),
    input: .init(latitude: latitude, longitude: longitude),
  ).result()
}
