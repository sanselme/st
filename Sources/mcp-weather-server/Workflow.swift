// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import AISDKProvider
import Temporal

@Workflow
struct GetAlers {
  /// Get weather alerts for a US state.
  ///
  /// - Parameters:
  ///   - context: The workflow context
  ///   - state: Two-letter US state code (e.g. CA, NY)
  func run(context: WorkflowContext<Self>, input state: String) async throws -> String {
    let url = "\(nwsAPIBase)/alerts/active/area/\(state)"
    let data = try await context.executeActivity(
      WeatherActivities.Activities.MakeNWSRequest.self,
      options: .init(
        scheduleToCloseTimeout: .seconds(40),
        retryPolicy: .default,
      ),
      input: url,
    )

    guard case .object(let root)? = data, case .array(let features)? = root["features"] else {
      return "Unable to fetch alerts or no alerts found."
    }

    guard !features.isEmpty else { return "No active alerts for this state." }
    return features.map { formatAlert(feature: $0) }.joined(separator: "\n---\n")
  }
}

@Workflow
struct GetForecast {
  struct GetForecastInput: Codable, Sendable {
    let latitude: Double
    let longitude: Double
  }

  /// Get weather forecast for a location.
  ///
  /// - Parameters:
  ///   - context: The workflow context
  ///   - input: Latitude and Longitude of the location
  func run(context: WorkflowContext<Self>, input: GetForecastInput) async throws -> String {
    // First get the forecast grid endpoint
    let pointsURL = "\(nwsAPIBase)/points/\(input.latitude),\(input.longitude)"
    let pointsData = try await context.executeActivity(
      WeatherActivities.Activities.MakeNWSRequest.self,
      options: .init(
        scheduleToCloseTimeout: .seconds(40),
        retryPolicy: .default,
      ),
      input: pointsURL,
    )

    // Get the forecast URL from the points response
    guard case .object(let pointsRoot)? = pointsData,
      case .object(let pointsProps)? = pointsRoot["properties"],
      case .string(let forecastURL)? = pointsProps["forecast"]
    else {
      return "Unable to fetch forecast data for this location."
    }

    let forecastData = try await context.executeActivity(
      WeatherActivities.Activities.MakeNWSRequest.self,
      options: .init(
        scheduleToCloseTimeout: .seconds(40),
        retryPolicy: .default,
      ),
      input: forecastURL,
    )

    guard case .object(let forecastRoot)? = forecastData,
      case .object(let forecastProps)? = forecastRoot["properties"],
      case .array(let periods)? = forecastProps["periods"]
    else {
      return "Unable to fetch detailed forecast."
    }

    // Format the periods into a readable forecast (only the next 5)
    let forecasts = periods.prefix(5).map { formatPeriod($0) }
    return forecasts.joined(separator: "\n---\n")
  }
}

// MARK: - Helpers

private extension GetAlers {
  /// Format an alert feature into a readable string.
  func formatAlert(feature: JSONValue) -> String {
    var props: [String: JSONValue] = [:]
    if case .object(let feature) = feature, case .object(let object)? = feature["properties"] {
      props = object
    }

    func field(_ key: String, default fallback: String) -> String {
      if case .string(let value)? = props[key] { return value }
      return fallback
    }

    return """
      Event: \(field("event", default: "Unknown"))
      Area: \(field("areaDesc", default: "Unknown"))
      Severity: \(field("severity", default: "Unknown"))
      Description: \(field("description", default: "No description available"))
      Instructions: \(field("instruction", default: "No specific instructions provided"))
      """
  }
}

private extension GetForecast {
  /// Format a forecast period into a readable string.
  func formatPeriod(_ period: JSONValue) -> String {
    var props: [String: JSONValue] = [:]
    if case .object(let object) = period {
      props = object
    }

    func text(_ key: String) -> String {
      switch props[key] {
      case .string(let value)?: value
      case .number(let value)?: String(Int(value))
      default: "Unknown"
      }
    }

    return """
      \(text("name")):
      Temperature: \(text("temperature"))°\(text("temperatureUnit"))
      Wind: \(text("windSpeed")) \(text("windDirection"))
      Forecast: \(text("detailedForecast"))
      """
  }
}

// MARK: - Retry Polciy Extension

private extension RetryPolicy {
  static let `default` = RetryPolicy(
    initialInterval: .seconds(2),
    backoffCoefficient: 1,
    maximumInterval: .seconds(60),
    // Infinite retries
    maximumAttempts: 0,
  )
}
