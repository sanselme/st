// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

import Foundation
import LiteLLM
import Temporal

@ActivityContainer
struct LiteLLMActivities {
  private let client: LiteLLMClient

  init(client: LiteLLMClient) { self.client = client }

  @Activity
  func create(request: LiteLLMRequest) async throws -> ChatResponse {
    do {
      return try await client.chat(
        model: request.model,
        messages: request.messages,
        temperature: request.temperature,
        maxTokens: request.maxTokens,
        responseFormat: request.responseFormat,
      )
    } catch let error as LiteLLMError {
      switch error {
      case .unknownModelAlias, .invalidRequest, .decoding, .cancelled:
        throw ApplicationError(message: error.description, type: "LiteLLMError", isNonRetryable: true)
      case .transport(let statusCode, _) where ![408, 409, 429, 500, 502, 503, 504].contains(statusCode):
        // e.g. 400/401/403/404: bad request, auth or not found
        throw ApplicationError(message: error.description, type: "LiteLLMError", isNonRetryable: true)
      case .transport, .provider:
        throw error
      }
    }
  }
}

// MARK: - Data Model

extension LiteLLMActivities {
  /// Lightweight container for the handful of LiteLLM options this sample surfaces.
  struct LiteLLMRequest: Codable, Sendable {
    var model: String
    var messages: [LLMMessage]

    // Optional knobs: limited to the most common tweaks
    var temperature: Double? = nil  // Controls response creativity without extra ceremony
    var maxTokens: Int? = nil  // Caps response length/cost
    var timeout: Double? = nil  // Lets the callers bound slow provider responses
    var responseFormat: ResponseFormat? = nil  // Hook for JSON/Object style responses

    // Escape hatch for advanced parameters we do not model explicitly
    var extraOptions: [String: JSONValue] = [:]
  }
}
