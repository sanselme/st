// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import ArgumentParser
import SwiftTemporalLibrary

let queue = "weather-task-queue"
let userAgent = "weather-app/1.0"
let nwsAPIBase = "https://api.weather.gov"

@main
struct Entrypoint: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "mcp-weather-server",
    version: "dev",
    subcommands: [Worker.self, WeatherMCP.self],
    defaultSubcommand: Worker.self,
  )
}
